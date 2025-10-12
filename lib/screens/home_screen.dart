import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/device_provider.dart';
import '../models/smart_device.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _addressController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DeviceProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('ESP32 Bluetooth Controller'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: provider.isConnected ? null : () => _showScanDialog(context),
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Estado de conexión
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: provider.isConnected ? Colors.green : Colors.red,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    provider.isConnected
                        ? Icons.bluetooth_connected
                        : Icons.bluetooth_disabled,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    provider.statusMessage,
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Campo para dirección Bluetooth
            TextField(
              controller: _addressController,
              decoration: InputDecoration(
                labelText: 'Device Address',
                hintText: 'Ej: 00:11:22:33:44:55',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Botones de conexión
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: provider.isConnected
                      ? null
                      : () async {
                          await provider.connect(_addressController.text.trim());
                        },
                  icon: const Icon(Icons.bluetooth_connected),
                  label: const Text('Connect'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: provider.isConnected ? provider.disconnect : null,
                  icon: const Icon(Icons.bluetooth_disabled),
                  label: const Text('Disconnect'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Control del LED principal
            Expanded(
              child: ListView.builder(
                itemCount: provider.devices.length,
                itemBuilder: (context, index) {
                  final SmartDevice device = provider.devices[index];
                  return Card(
                    color: Colors.grey.shade900,
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: ListTile(
                      leading: Icon(
                        Icons.lightbulb,
                        color: device.isOn ? Colors.yellow : Colors.white38,
                        size: 32,
                      ),
                      title: Text(device.name),
                      subtitle: Text(device.isOn ? 'ON' : 'OFF'),
                      trailing: Switch(
                        value: device.isOn,
                        onChanged: provider.isConnected
                            ? (_) => provider.toggleLed(device.id)
                            : null,
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 10),

            // Área de respuesta
            Align(
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'ESP32 Response:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    onPressed: () => provider.clearResponse(),
                    tooltip: 'Clear response',
                  ),
                ],
              ),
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
                reverse: true,
                child: Text(
                  provider.consoleText.isEmpty
                      ? 'Waiting for data...'
                      : provider.consoleText,
                  style: const TextStyle(color: Colors.greenAccent),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 🔍 Diálogo de escaneo Bluetooth
  Future<void> _showScanDialog(BuildContext context) async {
    final provider = context.read<DeviceProvider>();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Scanning for devices...'),
        content: FutureBuilder(
          future: provider.scanForDevices(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 80,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final devices = snapshot.data ?? [];
            if (devices.isEmpty) {
              return const Text('No devices found.');
            }
            return SizedBox(
              height: 200,
              width: double.maxFinite,
              child: ListView.builder(
                itemCount: devices.length,
                itemBuilder: (context, index) {
                  final d = devices[index];
                  return ListTile(
                    title: Text(d.name ?? "Unknown"),
                    subtitle: Text(d.address),
                    onTap: () {
                      _addressController.text = d.address;
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
