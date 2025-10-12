// lib/bluetooth_service.dart
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';

import '../models/sensor_data.dart';
import '../helpers/database_helper.dart';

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

  // --- THIS IS THE UPDATED FUNCTION ---
  Future<void> sendCommand(String command) async {
    // This will print the command to the VSC terminal.
    print("Attempting to send command: $command");

    if (isConnected) {
      try {
        connection!.output.add(Uint8List.fromList(utf8.encode("$command\r\n")));
        await connection!.output.allSent;
        
        // Confirmation message
        print("Command sent successfully!");

      } catch (e) {
        _statusMessage = 'Error sending command: ${e.toString()}';
        
        // This will print the specific error.
        print("!!! ERROR in sendCommand: ${e.toString()}");
        
        notifyListeners();
      }
    } else {
      _statusMessage = 'Cannot send command. No connection.';
      
      // This helps debug connection issues.
      print("SendCommand failed: Not connected.");

      notifyListeners();
    }
  }

  // --- Feature-specific commands ---
  Future<void> requestSensorData() async {
    final command = {'action': 'read_sensors'};
    await sendCommand(json.encode(command));
    _statusMessage = 'Requesting sensor data...';
    notifyListeners();
  }

  Future<void> controlLED(int ledId, bool isOn) async {
    final command = {
      'action': 'control_led',
      'led_id': ledId,
      'state': isOn ? 'on' : 'off'
    };
    await sendCommand(json.encode(command));
    _statusMessage = 'LED $ledId turned ${isOn ? 'ON' : 'OFF'}';
    notifyListeners();
  }

  Future<void> setServoAngle(int angle) async {
    if (angle < 0 || angle > 180) {
      _statusMessage = 'Invalid angle. Must be 0-180';
      notifyListeners();
      return;
    }
    final command = {'action': 'angle', 'value': angle};
    await sendCommand(json.encode(command));
    _statusMessage = 'Servo moved to $angle degrees';
    notifyListeners();
  }

  @override
  void dispose() {
    _stateSubscription?.cancel();
    disconnect();
    super.dispose();
  }
}