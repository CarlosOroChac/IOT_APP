// lib/screens/led_control_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/bluetooth_service.dart';

class LedControlPage extends StatefulWidget {
  @override
  _LedControlPageState createState() => _LedControlPageState();
}

class _LedControlPageState extends State<LedControlPage> {
  bool _led1State = false;
  bool _led2State = false;

  @override
  Widget build(BuildContext context) {
    final bluetoothService = Provider.of<BluetoothService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(title: Text('Control de LEDs')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            ListTile(
              title: Text('LED 1'),
              trailing: Switch(
                value: _led1State,
                onChanged: (bool newValue) {
                  setState(() {
                    _led1State = newValue;
                  });
                  bluetoothService.controlLED(1, newValue);
                },
              ),
            ),
            ListTile(
              title: Text('LED 2'),
              trailing: Switch(
                value: _led2State,
                onChanged: (bool newValue) {
                  setState(() {
                    _led2State = newValue;
                  });
                  bluetoothService.controlLED(2, newValue);
                },
              ),
            ),
            Spacer(),
            Consumer<BluetoothService>(
              builder: (context, service, child) => Text('Estado: ${service.statusMessage}'),
            ),
            SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}