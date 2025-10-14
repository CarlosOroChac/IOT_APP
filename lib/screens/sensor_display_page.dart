// lib/screens/sensor_display_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/bluetooth_service.dart';
import '../helpers/database_helper.dart';
import '../widgets/semi_circle_gauge.dart';
import 'dart:async';

class SensorDisplayPage extends StatefulWidget {
  const SensorDisplayPage({super.key});
  @override
  State<SensorDisplayPage> createState() => _SensorDisplayPageState();
}

class _SensorDisplayPageState extends State<SensorDisplayPage> {
  Timer? _timer;
  StreamSubscription<void>? _dataSubscription;
  List<Map<String, dynamic>> _readings = [];
  double _lastTemp = 0.0;
  double _lastHum = 0.0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    final bluetoothService = Provider.of<BluetoothService>(context, listen: false);

    // 1. Carga los datos iniciales
    _refreshReadings();

    // 2. Escucha los nuevos datos que llegan del BluetoothService
    _dataSubscription = bluetoothService.onNewData.listen((_) {
      print("New data received, refreshing Temp/Hum page.");
      _refreshReadings();
    });

    // 3. Inicia un temporizador para auto-refrescar cada 8 segundos
    _timer = Timer.periodic(const Duration(seconds: 8), (Timer t) {
      if (mounted && bluetoothService.isConnected) {
        print("Auto-requesting Temp/Hum data...");
        bluetoothService.requestSensorData();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _dataSubscription?.cancel(); // Cancela la suscripción
    super.dispose();
  }

  Future<void> _refreshReadings() async {
    setState(() => _isLoading = true);
    final data = await DatabaseHelper.instance.getTempHumReadings();
    if (mounted) {
      setState(() {
        _readings = data;
        if (_readings.isNotEmpty) {
          _lastTemp = _readings.first['temperature'] ?? 0.0;
          _lastHum = _readings.first['humidity'] ?? 0.0;
        }
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bluetoothService = Provider.of<BluetoothService>(context, listen: false);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Environment Monitor'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => bluetoothService.requestSensorData(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(children: [
              Expanded(child: SemiCircleGauge(title: 'Temperature', value: _lastTemp, unit: '°C', minimum: 0, maximum: 50, gaugeColor: Colors.orange)),
              Expanded(child: SemiCircleGauge(title: 'Humidity', value: _lastHum, unit: '%', minimum: 0, maximum: 100, gaugeColor: Colors.blue)),
            ]),
          ),
          const Divider(thickness: 1),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _readings.isEmpty
                    ? const Center(child: Text('No history found.'))
                    : ListView.builder(
                        itemCount: _readings.length,
                        itemBuilder: (context, index) {
                          final reading = _readings[index];
                          final timestamp = DateTime.parse(reading['timestamp']);
                          return ListTile(
                            leading: const Icon(Icons.thermostat_auto_outlined),
                            title: Text('Temp: ${reading['temperature']?.toStringAsFixed(1)}°C  |  Humidity: ${reading['humidity']?.toStringAsFixed(1)}%'),
                            subtitle: Text(timestamp.toLocal().toString().substring(0, 19)),
                            dense: true,
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}