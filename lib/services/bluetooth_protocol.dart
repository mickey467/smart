import '../models/door_event.dart';

sealed class BoardMessage {
  const BoardMessage(this.raw);
  final String raw;
}

final class TempMessage extends BoardMessage {
  const TempMessage(super.raw, this.celsius);
  final double celsius;
}

final class DoorMessage extends BoardMessage {
  const DoorMessage(super.raw, this.state);
  final DoorState state;
}

final class AlarmMessage extends BoardMessage {
  const AlarmMessage(super.raw, this.active);
  final bool active;
}

/// `ACK:LAMP:1` (isAck = true) or a bare status line such as `LAMP:1`
/// (isAck = false) that the board may send in reply to `STATUS?`.
final class KeyValueMessage extends BoardMessage {
  const KeyValueMessage(super.raw, this.key, this.value, {required this.isAck});
  final String key; // LAMP | PLUG | LIMIT
  final String value;
  final bool isAck;
}

/// Exact command strings of the firmware protocol (no newline).
class Commands {
  Commands._();
  static String lamp(bool on) => 'LAMP:${on ? 1 : 0}';
  static String plug(bool on) => 'PLUG:${on ? 1 : 0}';
  static String limit(int celsius) => 'LIMIT:$celsius';
  static const String status = 'STATUS?';
}

/// Line-based parser. Buffers partial data, handles several messages per read
/// and ignores malformed lines.
class LineParser {
  String _buffer = '';

  void reset() => _buffer = '';

  List<BoardMessage> feed(List<int> bytes) {
    _buffer += String.fromCharCodes(bytes);
    final out = <BoardMessage>[];
    int idx;
    while ((idx = _buffer.indexOf('\n')) >= 0) {
      final line = _buffer.substring(0, idx);
      _buffer = _buffer.substring(idx + 1);
      final m = parseLine(line);
      if (m != null) out.add(m);
    }
    if (_buffer.length > 256) _buffer = ''; // runaway garbage protection
    return out;
  }

  static final RegExp _onOff = RegExp(r'^(LAMP|PLUG):([01])$');
  static final RegExp _limit = RegExp(r'^(LIMIT):(-?\d{1,3})$');

  static KeyValueMessage? _kv(String raw, String upper, {required bool isAck}) {
    final m = _onOff.firstMatch(upper) ?? _limit.firstMatch(upper);
    if (m == null) return null;
    return KeyValueMessage(raw, m.group(1)!, m.group(2)!, isAck: isAck);
  }

  static BoardMessage? parseLine(String input) {
    final line = input.trim();
    if (line.isEmpty) return null;
    final upper = line.toUpperCase();

    if (upper.startsWith('ACK:')) {
      return _kv(line, upper.substring(4), isAck: true);
    }
    if (upper.startsWith('TEMP:')) {
      final v = double.tryParse(upper.substring(5).trim());
      if (v == null || !v.isFinite || v < -55 || v > 150) return null;
      return TempMessage(line, v);
    }
    if (upper == 'DOOR:OPEN') return DoorMessage(line, DoorState.open);
    if (upper == 'DOOR:CLOSED') return DoorMessage(line, DoorState.closed);
    if (upper == 'ALARM:1') return AlarmMessage(line, true);
    if (upper == 'ALARM:0') return AlarmMessage(line, false);
    return _kv(line, upper, isAck: false);
  }
}
