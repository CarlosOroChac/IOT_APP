// lib/screens/servo_control_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/bluetooth_service.dart';

class ServoControlPage extends StatefulWidget {
  @override
  _ServoControlPageState createState() => _ServoControlPageState();
}

class _ServoControlPageState extends State<ServoControlPage> {
  double _currentAngle = 90.0;

  @override
  Widget build(BuildContext context) {
    final bluetoothService = Provider.of<BluetoothService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(title: Text('Control de Servomotor')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Ángulo: ${_currentAngle.round()}°', style: Theme.of(context).textTheme.headlineMedium),
            Slider(
              value: _currentAngle,
              min: 0,
              max: 180,
              divisions: 180,
              label: _currentAngle.round().toString(),
              onChanged: (double value) {
                setState(() {
                  _currentAngle = value;
                });
              },
              // Envía el comando solo cuando el usuario suelta el slider
              onChangeEnd: (double value) {
                bluetoothService.setServoAngle(value.round());
              },
            ),
            SizedBox(height: 30),
            Consumer<BluetoothService>(
              builder: (context, service, child) => Text('Estado: ${service.statusMessage}'),
            ),
          ],
        ),
      ),
    );
  }
} 