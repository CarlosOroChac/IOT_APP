// lib/bluetooth_service.dart
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';

import '../models/sensor_data.dart';
import '../helpers/database_helper.dart'; // Import the database helper

class BluetoothService extends ChangeNotifier {
  // Bluetooth State
  BluetoothState _bluetoothState = BluetoothState.UNKNOWN;
  final FlutterBluetoothSerial _bluetooth = FlutterBluetoothSerial.instance;
  StreamSubscription<BluetoothState>? _stateSubscription;

  // Connection State
  BluetoothConnection? connection;
  bool get isConnected => connection != null && connection!.isConnected;

  // App State
  String _statusMessage = 'Disconnected';
  SensorData? _currentSensorData;

  // --- PUBLIC GETTERS ---
  String get statusMessage => _statusMessage;
  SensorData? get currentSensorData => _currentSensorData;
  BluetoothState get bluetoothState => _bluetoothState;

  BluetoothService() {
    FlutterBluetoothSerial.instance.state.then((state) {
      _bluetoothState = state;
      notifyListeners();
    });

    _stateSubscription = _bluetooth.onStateChanged().listen((BluetoothState state) {
      _bluetoothState = state;
      notifyListeners();
    });
  }

  Future<List<BluetoothDevice>> getPairedDevices() async {
    try {
      return await _bluetooth.getBondedDevices();
    } catch (e) {
      print("Error getting paired devices: $e");
      return [];
    }
  }

  Future<void> connect(BluetoothDevice device) async {
    if (isConnected) await disconnect();
    try {
      _statusMessage = 'Connecting...';
      notifyListeners();
      connection = await BluetoothConnection.toAddress(device.address);
      _statusMessage = 'Connected to ${device.name}';
      notifyListeners();
      _listenToBluetoothData();
    } catch (e) {
      _statusMessage = 'Error connecting: ${e.toString()}';
      notifyListeners();
    }
  }

  Future<void> disconnect() async {
    await connection?.close();
    connection = null;
    _statusMessage = 'Disconnected';
    notifyListeners();
  }

  void _listenToBluetoothData() {
    connection?.input?.listen((Uint8List data) {
      try {
        String dataString = utf8.decode(data);
        final jsonData = json.decode(dataString);
        
        if (jsonData['type'] == 'sensor') {
          _currentSensorData = SensorData.fromJson(jsonData);
          
          // --- THIS IS THE KEY CHANGE ---
          // Save the reading to the local database.
          DatabaseHelper.instance.createReading(_currentSensorData!);
          
          _statusMessage = 'Sensor data updated and saved!';
          notifyListeners();
        }
      } catch (e) {
        print('Error parsing incoming data: $e');
      }
    }).onDone(() {
      _statusMessage = 'Disconnected by device';
      notifyListeners();
    });
  }

  Future<void> sendCommand(String command) async {
    if (isConnected) {
      try {
        connection!.output.add(Uint8List.fromList(utf8.encode(command + "\r\n")));
        await connection!.output.allSent;
      } catch (e) {
        _statusMessage = 'Error sending command: ${e.toString()}';
        notifyListeners();
      }
    } else {
      _statusMessage = 'Cannot send command. No connection.';
      notifyListeners();
    }
  }

  // --- Feature-specific commands ---
  Future<void> requestSensorData() async { /* ... same as before ... */ }
  Future<void> controlLED(int ledId, bool isOn) async { /* ... same as before ... */ }
  Future<void> setServoAngle(int angle) async { /* ... same as before ... */ }

  @override
  void dispose() {
    _stateSubscription?.cancel();
    disconnect();
    super.dispose();
  }
}