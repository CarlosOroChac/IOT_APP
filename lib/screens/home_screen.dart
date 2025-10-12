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
      _checkBluetoothStateAndGetDevices();
    });
  }

  void _checkBluetoothStateAndGetDevices() {
    final bluetoothService = Provider.of<BluetoothService>(context, listen: false);
    // Listen for state changes to auto-refresh devices list when BT is turned on
    bluetoothService.addListener(() {
      if (mounted && bluetoothService.bluetoothState.isEnabled && _devices.isEmpty) {
        _getPairedDevices();
      }
    });
    // Initial check
    if (bluetoothService.bluetoothState.isEnabled) {
      _getPairedDevices();
    }
  }

  Future<void> _getPairedDevices() async {
    final bluetoothService = Provider.of<BluetoothService>(context, listen: false);
    List<BluetoothDevice> devices = await bluetoothService.getPairedDevices();
    if (!mounted) return;
    setState(() {
      _devices = devices;
      // Ensure the selected device is still in the list
      if (_selectedDevice != null && !_devices.any((d) => d.address == _selectedDevice!.address)) {
        _selectedDevice = null;
      }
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
            onPressed: _getPairedDevices,
          ),
        ],
      ),
      // We use Consumer to listen to changes in BluetoothService
      body: Consumer<BluetoothService>(
        builder: (context, service, child) {
          // If Bluetooth is off, show a dedicated message
          if (!service.bluetoothState.isEnabled) {
            return _buildBluetoothOffUI(context);
          }
          // Otherwise, build the main control panel UI
          return _buildControlPanel(context, service);
        },
      ),
    );
  }

  // Widget for when Bluetooth is disabled
  Widget _buildBluetoothOffUI(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.bluetooth_disabled, size: 80.0, color: Colors.grey),
            const SizedBox(height: 20),
            Text(
              'Bluetooth is turned off',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Please enable Bluetooth to continue.',
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // Main UI widget
  Widget _buildControlPanel(BuildContext context, BluetoothService service) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              service.statusMessage,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            
            // Device selection dropdown
            DropdownButtonFormField<BluetoothDevice>(
              decoration: const InputDecoration(
                labelText: 'Select Paired Device',
                border: OutlineInputBorder(),
              ),
              value: _selectedDevice,
              onChanged: (device) {
                setState(() {
                  _selectedDevice = device;
                });
              },
              items: _devices.map((device) {
                return DropdownMenuItem(
                  value: device,
                  child: Text(device.name ?? 'Unknown Device (${device.address})'),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),

            // Connect/Disconnect buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _selectedDevice == null || service.isConnected ? null : () => service.connect(_selectedDevice!),
                    child: const Text('Connect'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: service.isConnected ? () => service.disconnect() : null,
                    style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
                    child: const Text('Disconnect'),
                  ),
                ),
              ],
            ),
            const Divider(height: 40, thickness: 1, indent: 20, endIndent: 20),

            // --- Navigation Buttons ---
            _buildNavigationButton(
              context,
              icon: Icons.thermostat,
              label: 'Sensor Monitor',
              isEnabled: service.isConnected,
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => SensorDisplayPage())),
            ),
            const SizedBox(height: 12),
            _buildNavigationButton(
              context,
              icon: Icons.lightbulb_outline,
              label: 'LED Control',
              isEnabled: service.isConnected,
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => LedControlPage())),
            ),
            const SizedBox(height: 12),
            _buildNavigationButton(
              context,
              icon: Icons.rotate_right,
              label: 'Servo Control',
              isEnabled: service.isConnected,
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => ServoControlPage())),
            ),
            const SizedBox(height: 12),
            _buildNavigationButton(
              context,
              icon: Icons.history,
              label: 'View History',
              isEnabled: true, // History is always available
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => HistoryPage())),
            ),
          ],
        ),
      ),
    );
  }

  // Helper method to create styled navigation buttons
  Widget _buildNavigationButton(BuildContext context, {required IconData icon, required String label, required bool isEnabled, required VoidCallback onPressed}) {
    return ElevatedButton.icon(
      icon: Icon(icon),
      label: Text(label),
      onPressed: isEnabled ? onPressed : null,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12),
        textStyle: const TextStyle(fontSize: 16),
      ),
    );
  }
}