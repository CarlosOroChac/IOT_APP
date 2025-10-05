import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ESP32 Bluetooth Controller',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blueGrey,
        brightness: Brightness.dark,
      ),
      home: const BluetoothPage(),
    );
  }
}

class BluetoothPage extends StatefulWidget {
  const BluetoothPage({super.key});
  @override
  State<BluetoothPage> createState() => _BluetoothPageState();
}

class _BluetoothPageState extends State<BluetoothPage> {
  FlutterBluetoothSerial bluetooth = FlutterBluetoothSerial.instance;
  BluetoothConnection? connection;
  List<BluetoothDevice> devices = [];
  BluetoothDevice? selectedDevice;
  bool isConnected = false;
  bool isScanning = false;
  bool ledState = false;
  String espResponse = '';

  // MODIFICACIÓN: Buffer para recibir datos de forma fiable
  Uint8List _dataBuffer = Uint8List(0);

  // MODIFICACIÓN: StreamSubscription para poder cancelar el escaneo
  StreamSubscription<BluetoothDiscoveryResult>? _discoveryStreamSubscription;

  @override
  void initState() {
    super.initState();
    requestPermissionsAndScan();
  }

  // MODIFICACIÓN: Se añade el método dispose para limpiar recursos
  @override
  void dispose() {
    _discoveryStreamSubscription?.cancel();
    if (isConnected && connection != null) {
      connection?.dispose();
      connection = null;
    }
    super.dispose();
  }

  // MODIFICACIÓN: Gestión de permisos robusta
  Future<void> requestPermissionsAndScan() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.bluetooth,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ].request();

    if (statuses[Permission.bluetoothScan]!.isGranted &&
        statuses[Permission.bluetoothConnect]!.isGranted &&
        statuses[Permission.location]!.isGranted) {
      scanDevices();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Permissions denied. Cannot scan for devices.')),
        );
      }
    }
  }

  Future<void> scanDevices() async {
    setState(() {
      isScanning = true;
      devices = [];
    });

    // MODIFICACIÓN: Se guarda la subscripción para poder cancelarla
    _discoveryStreamSubscription = bluetooth.startDiscovery().listen((r) {
      final device = r.device;
      if (!devices.any((d) => d.address == device.address) &&
          (device.name != null && device.name!.isNotEmpty)) {
        setState(() {
          devices.add(device);
        });
      }
    });

    _discoveryStreamSubscription!.onDone(() {
      setState(() => isScanning = false);
    });

    // MODIFICACIÓN: Se añade un temporizador para detener el escaneo
    Timer(const Duration(seconds: 15), () {
      _discoveryStreamSubscription?.cancel();
      if (mounted) {
        setState(() => isScanning = false);
      }
    });
  }

  Future<void> connectDevice() async {
    if (selectedDevice == null) return;
    
    // Detener el escaneo antes de conectar
    _discoveryStreamSubscription?.cancel();
    if (mounted) {
      setState(() => isScanning = false);
    }

    try {
      connection = await BluetoothConnection.toAddress(selectedDevice!.address);
      setState(() => isConnected = true);

      connection!.input?.listen((Uint8List data) {
        // MODIFICACIÓN: Lógica de buffer para recibir datos completos
        _dataBuffer = Uint8List.fromList(_dataBuffer + data);
        String dataString = String.fromCharCodes(data);
        
        if (dataString.contains('\n')) {
          String fullMessage = String.fromCharCodes(_dataBuffer).trim();
          if (mounted) {
            setState(() {
              espResponse += '$fullMessage\n'; // Añade el mensaje completo a la respuesta
            });
          }
          _dataBuffer = Uint8List(0); // Limpia el buffer
        }

      }).onDone(() {
        if (mounted) {
          setState(() => isConnected = false);
        }
      });
    } catch (e) {
      debugPrint("Error connecting: $e");
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to connect: $e')),
        );
      }
    }
  }

  void disconnectDevice() {
    connection?.dispose();
    setState(() {
      isConnected = false;
      connection = null;
    });
  }

  void sendCmd(String cmd) {
    if (isConnected && connection != null) {
      connection!.output.add(Uint8List.fromList("$cmd\n".codeUnits));
      connection!.output.allSent;
    }
  }

  void toggleLed() {
    if (!isConnected) return;
    ledState = !ledState;
    sendCmd(ledState ? 'LED_ON' : 'LED_OFF');
    setState(() {});
  }
  
  void clearResponse() {
    setState(() {
      espResponse = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ESP32 Bluetooth Controller'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: isScanning ? null : scanDevices,
            icon: isScanning
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.search),
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text('Available Devices',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.builder(
                itemCount: devices.length,
                itemBuilder: (context, index) {
                  BluetoothDevice device = devices[index];
                  return Card(
                    color: selectedDevice == device
                        ? Colors.blueGrey.shade700
                        : Colors.grey.shade800,
                    child: ListTile(
                      title: Text(device.name ?? "Unknown"),
                      subtitle: Text(device.address),
                      trailing: Icon(
                        selectedDevice == device
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: Colors.white,
                      ),
                      onTap: () => setState(() => selectedDevice = device),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: (selectedDevice == null || isConnected) ? null : connectDevice,
                  icon: const Icon(Icons.bluetooth_connected),
                  label: const Text('Connect'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: isConnected ? disconnectDevice : null,
                  icon: const Icon(Icons.bluetooth_disabled),
                  label: const Text('Disconnect'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: isConnected ? () => sendCmd('PING') : null,
                  child: const Text('PING'),
                ),
                ElevatedButton(
                  onPressed: isConnected ? toggleLed : null,
                  child: Text(ledState ? 'LED OFF' : 'LED ON'),
                ),
                ElevatedButton(
                  onPressed: isConnected ? () => sendCmd('STATUS') : null,
                  child: const Text('STATUS'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('ESP32 Response:',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  onPressed: clearResponse,
                  tooltip: 'Clear response',
                ),
              ],
            ),
            Container(
              width: double.infinity,
              height: 120,
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blueGrey),
              ),
              child: SingleChildScrollView(
                reverse: true, // Para que siempre muestre lo último
                child: Text(
                  espResponse.isEmpty ? 'Waiting for data...' : espResponse,
                  style: const TextStyle(color: Colors.greenAccent),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}