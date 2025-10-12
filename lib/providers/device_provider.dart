import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import '../models/smart_device.dart';
import '../services/bluetooth_service.dart';

class DeviceProvider extends ChangeNotifier {
  final BluetoothService _bluetoothService;
  bool _isConnected = false;
  String _statusMessage = 'Disconnected';
  String _consoleText = '';
  List<SmartDevice> _devices = [];
  StreamSubscription<String>? _dataSub;

  DeviceProvider(this._bluetoothService) {
    _initializeDevices();
    _listenToBluetooth();
  }

  List<SmartDevice> get devices => List.unmodifiable(_devices);
  bool get isConnected => _isConnected;
  String get statusMessage => _statusMessage;
  String get consoleText => _consoleText;

  void _initializeDevices() {
    _devices = [
      SmartDevice(id: 'led1', name: 'Main LED', type: DeviceType.led),
    ];
  }

  void _listenToBluetooth() {
    _dataSub = _bluetoothService.dataStream.listen((data) {
      if (data.contains('DISCONNECTED')) {
        _isConnected = false;
        _statusMessage = 'Disconnected';
      } else {
        _consoleText += "$data\n";
        _statusMessage = 'ESP32: $data';
      }
      notifyListeners();
    });
  }

  Future<void> connect(String address) async {
    try {
      _statusMessage = 'Connecting...';
      notifyListeners();
      await _bluetoothService.connect(address);
      _isConnected = true;
      _statusMessage = 'Connected successfully';
      notifyListeners();
    } catch (e) {
      _statusMessage = 'Connection failed: $e';
      _isConnected = false;
      notifyListeners();
    }
  }

  Future<void> disconnect() async {
    await _bluetoothService.disconnect();
    _isConnected = false;
    _statusMessage = 'Disconnected';
    notifyListeners();
  }

  Future<void> toggleLed(String id) async {
    final device = _devices.firstWhere((d) => d.id == id);
    device.isOn = !device.isOn;
    await _bluetoothService.sendCommand(device.isOn ? 'LED_ON' : 'LED_OFF');
    _statusMessage = '${device.name} turned ${device.isOn ? "on" : "off"}';
    notifyListeners();
  }

  Future<List<BluetoothDevice>> scanForDevices() async {
    return await _bluetoothService.scanDevices();
  }

  void clearResponse() {
    _consoleText = '';
    notifyListeners();
  }

  @override
  void dispose() {
    _dataSub?.cancel();
    _bluetoothService.dispose();
    super.dispose();
  }
}
