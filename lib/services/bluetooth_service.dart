import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';

class BluetoothService {
  final FlutterBluetoothSerial _bluetooth = FlutterBluetoothSerial.instance;
  BluetoothConnection? _connection;
  bool _isConnected = false;
  final StreamController<String> _dataController = StreamController.broadcast();

  Stream<String> get dataStream => _dataController.stream;

  Future<List<BluetoothDevice>> scanDevices() async {
    List<BluetoothDevice> devices = [];
    await for (final result in _bluetooth.startDiscovery()) {
      if (result.device.name != null && result.device.name!.isNotEmpty) {
        if (!devices.any((d) => d.address == result.device.address)) {
          devices.add(result.device);
        }
      }
    }
    return devices;
  }

  Future<void> connect(String address) async {
    _connection = await BluetoothConnection.toAddress(address);
    _isConnected = true;
    _connection!.input?.listen((Uint8List data) {
      final message = String.fromCharCodes(data).trim();
      _dataController.add(message);
    }).onDone(() {
      _isConnected = false;
      _dataController.add('DISCONNECTED');
    });
  }

  Future<void> disconnect() async {
    await _connection?.close();
    _connection = null;
    _isConnected = false;
  }

  bool get isConnected => _isConnected;

  Future<void> sendCommand(String cmd) async {
    if (_isConnected && _connection != null) {
      _connection!.output.add(Uint8List.fromList("$cmd\n".codeUnits));
      await _connection!.output.allSent;
    }
  }

  void dispose() {
    _dataController.close();
  }
}
