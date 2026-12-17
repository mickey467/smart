import 'package:flutter_test/flutter_test.dart';
import 'package:homeflow/models/door_event.dart';
import 'package:homeflow/services/bluetooth_protocol.dart';

List<int> b(String s) => s.codeUnits;

void main() {
  group('LineParser', () {
    test('parses every message type', () {
      final p = LineParser();
      final out = p.feed(b('TEMP:27.5\nDOOR:OPEN\nDOOR:CLOSED\nALARM:1\nALARM:0\nACK:LAMP:1\nACK:LIMIT:30\n'));
      expect(out.length, 7);
      expect((out[0] as TempMessage).celsius, 27.5);
      expect((out[1] as DoorMessage).state, DoorState.open);
      expect((out[2] as DoorMessage).state, DoorState.closed);
      expect((out[3] as AlarmMessage).active, true);
      expect((out[4] as AlarmMessage).active, false);
      final ack = out[5] as KeyValueMessage;
      expect([ack.key, ack.value, ack.isAck], ['LAMP', '1', true]);
      expect((out[6] as KeyValueMessage).value, '30');
    });

    test('handles partial packets', () {
      final p = LineParser();
      expect(p.feed(b('TE')), isEmpty);
      expect(p.feed(b('MP:2')), isEmpty);
      final out = p.feed(b('6.0\n'));
      expect(out.length, 1);
      expect((out.first as TempMessage).celsius, 26.0);
    });

    test('handles multiple messages and a trailing partial one', () {
      final p = LineParser();
      final out = p.feed(b('TEMP:20.0\nDOOR:OPEN\nALA'));
      expect(out.length, 2);
      final rest = p.feed(b('RM:1\n'));
      expect((rest.single as AlarmMessage).active, true);
    });

    test('handles CRLF line endings', () {
      final out = LineParser().feed(b('DOOR:CLOSED\r\n'));
      expect((out.single as DoorMessage).state, DoorState.closed);
    });

    test('ignores malformed messages', () {
      final out = LineParser().feed(b('garbage\nTEMP:abc\nTEMP:\nTEMP:999\nDOOR:AJAR\nALARM:2\nACK:LAMP:5\nACK:FOO:1\n\n'));
      expect(out, isEmpty);
    });

    test('malformed line does not break following valid lines', () {
      final out = LineParser().feed(b('???\nTEMP:21.5\n'));
      expect(out.length, 1);
    });

    test('accepts bare status lines', () {
      final out = LineParser().feed(b('LAMP:1\nPLUG:0\nLIMIT:35\n'));
      expect(out.length, 3);
      expect(out.every((m) => m is KeyValueMessage && !m.isAck), true);
    });
  });

  group('Commands', () {
    test('format exactly as the firmware expects', () {
      expect(Commands.lamp(true), 'LAMP:1');
      expect(Commands.lamp(false), 'LAMP:0');
      expect(Commands.plug(true), 'PLUG:1');
      expect(Commands.plug(false), 'PLUG:0');
      expect(Commands.limit(30), 'LIMIT:30');
      expect(Commands.status, 'STATUS?');
    });
  });

  group('DoorTracker', () {
    final t0 = DateTime(2026, 1, 1, 12);
    test('first state is a baseline, not an event', () {
      expect(DoorTracker().update(DoorState.closed, t0), isNull);
    });
    test('repeated identical states produce no duplicates', () {
      final tr = DoorTracker()..update(DoorState.closed, t0);
      expect(tr.update(DoorState.closed, t0), isNull);
      expect(tr.update(DoorState.open, t0)?.state, DoorState.open);
      expect(tr.update(DoorState.open, t0), isNull);
      expect(tr.update(DoorState.closed, t0)?.state, DoorState.closed);
    });
    test('reset starts a new baseline', () {
      final tr = DoorTracker()..update(DoorState.closed, t0);
      tr.reset();
      expect(tr.update(DoorState.open, t0), isNull);
    });
  });

  test('DoorEvent JSON round trip', () {
    final e = DoorEvent(state: DoorState.open, time: DateTime.fromMillisecondsSinceEpoch(1700000000000));
    final back = DoorEvent.tryFromJson(e.toJson())!;
    expect(back.state, DoorState.open);
    expect(back.time, e.time);
    expect(DoorEvent.tryFromJson({'state': 'x', 'ts': 1}), isNull);
  });
}
