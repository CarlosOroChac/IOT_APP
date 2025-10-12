// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/bluetooth_service.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';

// Import all screens
import 'sensor_display_page.dart';
import 'led_control_page.dart';
import 'servo_control_page.dart';
import 'history_page.dart';

class HomeScreen extends StatefulWidget {
  // Added the key to the constructor to fix the warning.
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<BluetoothDevice> _devices = [];
  BluetoothDevice? _selectedDevice;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final bluetoothService = Provider.of<BluetoothService>(context, listen: false);
      if (bluetoothService.bluetoothState.isEnabled) {
        _getPairedDevices();
      }
    });
  }

  Future<void> _getPairedDevices() async {
    final bluetoothService = Provider.of<BluetoothService>(context, listen: false);
    List<BluetoothDevice> devices = await bluetoothService.getPairedDevices();
    if (!mounted) return;
    setState(() {
      _devices = devices;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('IoT Control Panel'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              final bluetoothService = Provider.of<BluetoothService>(context, listen: false);
              if (bluetoothService.bluetoothState.isEnabled) {
                 _getPairedDevices();
              }
            },
          ),
        ],
      ),
      body: Consumer<BluetoothService>(
        builder: (context, service, child) {
          if (service.bluetoothState != BluetoothState.STATE_ON) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.bluetooth_disabled, size: 80.0, color: Colors.grey),
                  const SizedBox(height: 20),
                  Text(
                    'Bluetooth is turned off',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    'Please enable it to connect to a device.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            );
          }

          return Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(service.statusMessage, style: const TextStyle(fontSize: 16)),
                    const SizedBox(height: 20),
                    
                    // --- FIXED DROPDOWNBUTTON ---
                    DropdownButton<BluetoothDevice>(
                      hint: const Text('Select a paired device'),
                      value: _selectedDevice,
                      onChanged: (device) {
                        setState(() {
                          _selectedDevice = device;
                        });
                      },
                      items: _devices.map((device) {
                        return DropdownMenuItem(
                          value: device,
                          child: Text(device.name ?? 'Unknown Device'),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),

                    // --- FIXED CONNECT/DISCONNECT BUTTONS ---
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton(
                          onPressed: _selectedDevice == null || service.isConnected
                              ? null
                              : () => service.connect(_selectedDevice!),
                          child: const Text('Connect'),
                        ),
                        const SizedBox(width: 20),
                        ElevatedButton(
                          onPressed: service.isConnected ? () => service.disconnect() : null,
                          child: const Text('Disconnect'),
                        ),
                      ],
                    ),
                    const Divider(height: 40, thickness: 1),

                    // --- NAVIGATION BUTTONS ---
                    ElevatedButton.icon(
                      icon: const Icon(Icons.thermostat),
                      label: const Text('Sensor Monitor'),
                      onPressed: service.isConnected ? () => Navigator.push(context, MaterialPageRoute(builder: (context) => SensorDisplayPage())) : null,
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.lightbulb_outline),
                      label: const Text('LED Control'),
                      onPressed: service.isConnected ? () => Navigator.push(context, MaterialPageRoute(builder: (context) => LedControlPage())) : null,
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.rotate_right),
                      label: const Text('Servo Control'),
                      onPressed: service.isConnected ? () => Navigator.push(context, MaterialPageRoute(builder: (context) => ServoControlPage())) : null,
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.history),
                      label: const Text('View History'),
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => HistoryPage())),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}