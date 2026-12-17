import 'dart:typed_data';

class LinkDevice {
  const LinkDevice(this.name, this.address);
  final String name;
  final String address;

  bool get looksLikeHc05 {
    final n = name.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    return n.contains('HC05') || n.contains('HC06');
  }
}

abstract class LinkConnection {
  /// Completes (onDone) when the link is lost.
  Stream<Uint8List> get input;
  Future<void> write(Uint8List data);
  Future<void> close();
}

abstract class BluetoothTransport {
  bool get isMock;
  Future<bool> isSupported();
  Future<bool> requestPermission();
  Future<bool> isEnabled();
  Future<bool> enable();
  Future<List<LinkDevice>> bondedDevices();
  Future<LinkConnection> connect(String address);
  Future<void> openAppSettings();
}
