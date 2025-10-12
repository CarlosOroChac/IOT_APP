// lib/screens/sensor_display_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/bluetooth_service.dart';

class SensorDisplayPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // Usamos 'Consumer' para que este widget se reconstruya cuando 'notifyListeners' es llamado
    return Scaffold(
      appBar: AppBar(title: Text('Monitor de Sensores')),
      body: Consumer<BluetoothService>(
        builder: (context, service, child) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Estado: ${service.statusMessage}'),
                SizedBox(height: 30),
                service.currentSensorData != null
                    ? Card(
                        elevation: 4,
                        margin: EdgeInsets.all(16),
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            children: [
                              Text(
                                'Temperatura: ${service.currentSensorData!.temperature.toStringAsFixed(1)} °C',
                                style: Theme.of(context).textTheme.headlineMedium,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'Humedad: ${service.currentSensorData!.humidity.toStringAsFixed(1)} %',
                                style: Theme.of(context).textTheme.headlineMedium,
                              ),
                            ],
                          ),
                        ),
                      )
                    : Text('Esperando datos del sensor...', style: TextStyle(fontSize: 18)),
                SizedBox(height: 30),
                ElevatedButton(
                  onPressed: () => service.requestSensorData(),
                  child: Text('Actualizar Datos'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}