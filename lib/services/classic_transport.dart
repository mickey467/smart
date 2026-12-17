import 'dart:typed_data';

import 'package:flutter_blue_classic/flutter_blue_classic.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import 'transport.dart';

/// Real Bluetooth Classic (SPP / RFCOMM) transport. This is the ONLY file that
/// touches the Bluetooth plugin, so a plugin API change is a one-file fix.
class ClassicTransport extends BluetoothTransport {
  final FlutterBlueClassic _fbc = FlutterBlueClassic();

  @override
  bool get isMock => false;

  @override
  Future<bool> isSupported() async => await _fbc.isSupported;

  @override
  Future<bool> requestPermission() async {
    final result = await [ph.Permission.bluetoothConnect, ph.Permission.bluetoothScan].request();
    final connect = result[ph.Permission.bluetoothConnect];
    return connect == null || connect.isGranted || connect.isLimited;
  }

  @override
  Future<bool> isEnabled() async => await _fbc.isEnabled;

  @override
  Future<bool> enable() async {
    _fbc.turnOn();
    for (var i = 0; i < 10; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (await _fbc.isEnabled) return true;
    }
    return false;
  }

  @override
  Future<List<LinkDevice>> bondedDevices() async {
    final list = await _fbc.bondedDevices ?? <BluetoothDevice>[];
    return list.map((d) => LinkDevice(d.name ?? 'Unknown device', d.address)).toList();
  }

  @override
  Future<LinkConnection> connect(String address) async {
    final c = await _fbc.connect(address);
    if (c == null) {
      throw Exception('Connection refused');
    }
    return _ClassicConnection(c);
  }

  @override
  Future<void> openAppSettings() async {
    await ph.openAppSettings();
  }
}

class _ClassicConnection implements LinkConnection {
  _ClassicConnection(this._c);
  final BluetoothConnection _c;

  @override
  Stream<Uint8List> get input => _c.input ?? const Stream<Uint8List>.empty();

  @override
  Future<void> write(Uint8List data) async {
    _c.output.add(data);
  }

  @override
  Future<void> close() async {
    await _c.close();
  }
}
