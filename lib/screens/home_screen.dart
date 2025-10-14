// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/bluetooth_service.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import 'sensor_display_page.dart';
import 'air_quality_page.dart';
import 'led_control_page.dart';
import 'servo_control_page.dart';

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
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkBluetoothStateAndGetDevices());
  }

  void _checkBluetoothStateAndGetDevices() {
    final bluetoothService = Provider.of<BluetoothService>(context, listen: false);
    bluetoothService.addListener(() {
      if (mounted && bluetoothService.bluetoothState.isEnabled && _devices.isEmpty) {
        _getPairedDevices();
      }
    });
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
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _getPairedDevices)],
      ),
      body: Consumer<BluetoothService>(
        builder: (context, service, child) {
          if (!service.bluetoothState.isEnabled) {
            return _buildBluetoothOffUI(context);
          }
          return _buildControlPanel(context, service);
        },
      ),
    );
  }

  Widget _buildBluetoothOffUI(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.bluetooth_disabled, size: 80.0, color: Colors.grey),
            const SizedBox(height: 20),
            Text('Bluetooth is turned off', style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('Please enable Bluetooth to continue.', style: Theme.of(context).textTheme.bodyLarge, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildControlPanel(BuildContext context, BluetoothService service) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(service.statusMessage, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
            const SizedBox(height: 20),
            DropdownButtonFormField<BluetoothDevice>(
              decoration: const InputDecoration(labelText: 'Select Paired Device', border: OutlineInputBorder()),
              value: _selectedDevice,
              onChanged: (device) => setState(() => _selectedDevice = device),
              items: _devices.map((device) => DropdownMenuItem(value: device, child: Text(device.name ?? device.address))).toList(),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: ElevatedButton(onPressed: _selectedDevice == null || service.isConnected ? null : () => service.connect(_selectedDevice!), child: const Text('Connect'))),
              const SizedBox(width: 12),
              Expanded(child: ElevatedButton(onPressed: service.isConnected ? () => service.disconnect() : null, style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error), child: const Text('Disconnect'))),
            ]),
            const Divider(height: 40, thickness: 1, indent: 20, endIndent: 20),
            _buildNavigationButton(context, icon: Icons.thermostat, label: 'Environment Monitor', isEnabled: service.isConnected, onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SensorDisplayPage()))),
            const SizedBox(height: 12),
            _buildNavigationButton(context, icon: Icons.air, label: 'Air Quality', isEnabled: service.isConnected, onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const AirQualityPage()))),
            const SizedBox(height: 12),
            _buildNavigationButton(context, icon: Icons.lightbulb_outline, label: 'LED Control', isEnabled: service.isConnected, onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => LedControlPage()))),
            const SizedBox(height: 12),
            _buildNavigationButton(context, icon: Icons.rotate_right, label: 'Servo Control', isEnabled: service.isConnected, onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => ServoControlPage()))),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigationButton(BuildContext context, {required IconData icon, required String label, required bool isEnabled, required VoidCallback onPressed}) {
    return ElevatedButton.icon(
      icon: Icon(icon),
      label: Text(label),
      onPressed: isEnabled ? onPressed : null,
      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), textStyle: const TextStyle(fontSize: 16)),
    );
  }
}