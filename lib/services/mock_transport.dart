import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'transport.dart';

/// Simulated board for UI testing. Only reachable from DEBUG builds.
class MockTransport extends BluetoothTransport {
  @override
  bool get isMock => true;
  @override
  Future<bool> isSupported() async => true;
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<bool> isEnabled() async => true;
  @override
  Future<bool> enable() async => true;
  @override
  Future<void> openAppSettings() async {}
  @override
  Future<List<LinkDevice>> bondedDevices() async =>
      const [LinkDevice('HC-05 (MOCK)', '00:00:00:00:00:00')];
  @override
  Future<LinkConnection> connect(String address) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return _MockConnection();
  }
}

class _MockConnection implements LinkConnection {
  _MockConnection() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  final StreamController<Uint8List> _ctl = StreamController<Uint8List>();
  late final Timer _timer;
  String _rx = '';
  bool _lamp = false, _plug = false, _doorOpen = false, _alarm = false;
  int _limit = 30;
  int _t = 0;

  double get _temp => 29 + 5 * sin(_t / 15);

  @override
  Stream<Uint8List> get input => _ctl.stream;

  void _raw(String s) {
    if (!_ctl.isClosed) _ctl.add(Uint8List.fromList(ascii.encode(s)));
  }

  void _send(String line) => _raw('$line\n');

  void _tick() {
    _t++;
    final line = 'TEMP:${_temp.toStringAsFixed(1)}\n';
    if (_t % 7 == 0) {
      // exercise the partial-packet path of the parser
      _raw(line.substring(0, 4));
      Timer(const Duration(milliseconds: 80), () => _raw(line.substring(4)));
    } else {
      _raw(line);
    }
    final a = _temp > _limit;
    if (a != _alarm) {
      _alarm = a;
      _send('ALARM:${a ? 1 : 0}');
    }
    if (_t % 20 == 0) {
      _doorOpen = !_doorOpen;
      _send(_doorOpen ? 'DOOR:OPEN' : 'DOOR:CLOSED');
    }
  }

  void _handle(String cmd) {
    if (cmd == 'STATUS?') {
      _send('LAMP:${_lamp ? 1 : 0}');
      _send('PLUG:${_plug ? 1 : 0}');
      _send(_doorOpen ? 'DOOR:OPEN' : 'DOOR:CLOSED');
      _send('TEMP:${_temp.toStringAsFixed(1)}');
      _send('ALARM:${_alarm ? 1 : 0}');
      return;
    }
    if (cmd == 'LAMP:1' || cmd == 'LAMP:0') {
      _lamp = cmd.endsWith('1');
    } else if (cmd == 'PLUG:1' || cmd == 'PLUG:0') {
      _plug = cmd.endsWith('1');
    } else if (cmd.startsWith('LIMIT:')) {
      final v = int.tryParse(cmd.substring(6));
      if (v == null) return;
      _limit = v;
    } else {
      return;
    }
    Timer(const Duration(milliseconds: 300), () => _send('ACK:$cmd'));
  }

  @override
  Future<void> write(Uint8List data) async {
    _rx += ascii.decode(data, allowInvalid: true);
    int idx;
    while ((idx = _rx.indexOf('\n')) >= 0) {
      final cmd = _rx.substring(0, idx).trim();
      _rx = _rx.substring(idx + 1);
      if (cmd.isNotEmpty) _handle(cmd);
    }
  }

  @override
  Future<void> close() async {
    _timer.cancel();
    await _ctl.close();
  }
}
