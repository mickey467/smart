import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import '../models/device_state.dart';
import 'bluetooth_protocol.dart';
import 'transport.dart';

class LinkEvent {
  const LinkEvent(this.status, {this.error, this.unexpected = false});
  final LinkStatus status;
  final String? error;
  final bool unexpected;
}

/// Owns the socket. The UI never touches it.
class BluetoothService {
  BluetoothService(this.transport);

  final BluetoothTransport transport;
  final LineParser _parser = LineParser();
  final StreamController<BoardMessage> _messages = StreamController<BoardMessage>.broadcast();
  final StreamController<LinkEvent> _events = StreamController<LinkEvent>.broadcast();

  LinkConnection? _conn;
  StreamSubscription<Uint8List>? _sub;
  LinkStatus _status = LinkStatus.disconnected;

  Stream<BoardMessage> get messages => _messages.stream;
  Stream<LinkEvent> get events => _events.stream;
  LinkStatus get status => _status;

  void _emit(LinkStatus s, {String? error, bool unexpected = false}) {
    _status = s;
    if (!_events.isClosed) _events.add(LinkEvent(s, error: error, unexpected: unexpected));
  }

  static String friendlyError(Object e) {
    final s = e.toString().toLowerCase();
    if (s.contains('read failed') || s.contains('socket') || s.contains('refused') || s.contains('unable to connect')) {
      return 'Could not connect. Check that the HC-05 is powered, paired and in range.';
    }
    return 'Connection failed: $e';
  }

  Future<bool> connect(LinkDevice device) async {
    if (_status != LinkStatus.disconnected) return false;
    _emit(LinkStatus.connecting);
    try {
      final conn = await transport.connect(device.address).timeout(const Duration(seconds: 15));
      _conn = conn;
      _parser.reset();
      _sub = conn.input.listen(
        _onData,
        onError: (Object _) => _onLost('Connection error'),
        onDone: () => _onLost('Connection lost'),
        cancelOnError: true,
      );
      _emit(LinkStatus.connected);
      unawaited(send(Commands.status)); // synchronise dashboard
      return true;
    } on TimeoutException {
      _emit(LinkStatus.disconnected, error: 'Connection timed out. Is the HC-05 powered and in range?');
      return false;
    } catch (e) {
      _emit(LinkStatus.disconnected, error: friendlyError(e));
      return false;
    }
  }

  void _onData(Uint8List data) {
    for (final m in _parser.feed(data)) {
      if (!_messages.isClosed) _messages.add(m);
    }
  }

  void _onLost(String reason) {
    final c = _conn;
    if (c == null) return;
    _conn = null;
    _sub?.cancel();
    _sub = null;
    unawaited(c.close().catchError((Object _) {}));
    _emit(LinkStatus.disconnected, error: reason, unexpected: true);
  }

  Future<void> disconnect() async {
    final c = _conn;
    if (c == null) {
      if (_status != LinkStatus.disconnected) _emit(LinkStatus.disconnected);
      return;
    }
    _conn = null;
    await _sub?.cancel();
    _sub = null;
    try {
      await c.close();
    } catch (_) {}
    _emit(LinkStatus.disconnected);
  }

  /// [command] has no newline; one is appended here.
  Future<bool> send(String command) async {
    final c = _conn;
    if (c == null) return false;
    try {
      await c.write(Uint8List.fromList(ascii.encode('$command\n')));
      return true;
    } catch (_) {
      _onLost('Could not send data');
      return false;
    }
  }

  Future<void> dispose() async {
    await disconnect();
    await _messages.close();
    await _events.close();
  }
}
