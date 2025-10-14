// lib/screens/air_quality_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/bluetooth_service.dart';
import '../helpers/database_helper.dart';
import '../widgets/semi_circle_gauge.dart';
import 'dart:async';

class AirQualityPage extends StatefulWidget {
  const AirQualityPage({super.key});
  @override
  State<AirQualityPage> createState() => _AirQualityPageState();
}

class _AirQualityPageState extends State<AirQualityPage> {
  Timer? _timer;
  StreamSubscription<void>? _dataSubscription;
  List<Map<String, dynamic>> _readings = [];
  double _lastValue = 0.0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    final bluetoothService = Provider.of<BluetoothService>(context, listen: false);
    
    _refreshReadings();

    _dataSubscription = bluetoothService.onNewData.listen((_) {
      print("New data received, refreshing Air Quality page.");
      _refreshReadings();
    });

    _timer = Timer.periodic(const Duration(seconds: 8), (Timer t) {
      if (mounted && bluetoothService.isConnected) {
        print("Auto-requesting Air Quality data...");
        bluetoothService.requestAirQualityData();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _dataSubscription?.cancel();
    super.dispose();
  }

  Future<void> _refreshReadings() async {
    setState(() => _isLoading = true);
    final data = await DatabaseHelper.instance.getAirQualityReadings();
    if (mounted) {
      setState(() {
        _readings = data;
        if (_readings.isNotEmpty) {
          _lastValue = _readings.first['airQuality'] ?? 0.0;
        }
        _isLoading = false;
      });
    }
  }

  // Se crea esta función para no repetir código
  Future<void> _requestDataAndRefresh() async {
    final bluetoothService = Provider.of<BluetoothService>(context, listen: false);
    await bluetoothService.requestAirQualityData();
    // No necesitamos el delay aquí porque la escucha automática (_dataSubscription) se encargará de refrescar
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Air Quality Monitor'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            // --- LÍNEA CORREGIDA ---
            // Ahora, al presionar, se llama a la función completa de refresco.
            onPressed: _requestDataAndRefresh,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SemiCircleGauge(
              title: 'Air Quality',
              value: _lastValue,
              unit: '',
              minimum: 0,
              maximum: 4095,
              gaugeColor: Colors.green,
            ),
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
                            leading: const Icon(Icons.air),
                            title: Text('Air Quality Value: ${reading['airQuality']?.toStringAsFixed(0)}'),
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