import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:homeflow/providers/home_provider.dart';
import 'package:homeflow/services/local_storage_service.dart';
import 'package:homeflow/services/transport.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeConn implements LinkConnection {
  final StreamController<Uint8List> ctl = StreamController<Uint8List>();
  final List<String> written = [];
  void push(String s) => ctl.add(Uint8List.fromList(ascii.encode(s)));
  @override
  Stream<Uint8List> get input => ctl.stream;
  @override
  Future<void> write(Uint8List data) async => written.add(ascii.decode(data));
  @override
  Future<void> close() async {
    if (!ctl.isClosed) await ctl.close();
  }
}

class FakeTransport extends BluetoothTransport {
  final FakeConn conn = FakeConn();
  @override
  bool get isMock => false;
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
  Future<List<LinkDevice>> bondedDevices() async => const [LinkDevice('HC-05', '00:11:22:33:44:55')];
  @override
  Future<LinkConnection> connect(String address) async => conn;
}

Future<void> pump() => Future<void>.delayed(const Duration(milliseconds: 30));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<(HomeProvider, FakeTransport)> setup() async {
    SharedPreferences.setMockInitialValues({});
    final storage = await LocalStorageService.create();
    final t = FakeTransport();
    final p = HomeProvider(
      storage: storage,
      realTransport: t,
      commandTimeout: const Duration(milliseconds: 150),
      enableReconnect: false,
    );
    await p.init();
    await p.connect(p.devices.first);
    await pump();
    return (p, t);
  }

  test('sends STATUS? after connecting', () async {
    final (p, t) = await setup();
    expect(t.conn.written.first, 'STATUS?\n');
    p.dispose();
  });

  test('toggle does not change state until ACK arrives', () async {
    final (p, t) = await setup();
    await p.setLamp(true);
    expect(p.lamp, isNull);
    expect(p.isPending('LAMP'), true);
    expect(t.conn.written.last, 'LAMP:1\n');
    await p.setLamp(true); // ignored while pending
    expect(t.conn.written.where((w) => w == 'LAMP:1\n').length, 1);
    t.conn.push('ACK:LAMP:1\n');
    await pump();
    expect(p.lamp, true);
    expect(p.isPending('LAMP'), false);
    p.dispose();
  });

  test('unacknowledged command times out with an error', () async {
    final (p, _) = await setup();
    await p.setPlug(true);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(p.isPending('PLUG'), false);
    expect(p.errorFor('PLUG'), isNotNull);
    expect(p.plug, isNull);
    p.dispose();
  });

  test('door events are only recorded on real changes', () async {
    final (p, t) = await setup();
    t.conn.push('DOOR:CLOSED\nDOOR:OPEN\nDOOR:OPEN\nDOOR:CLOSED\nDOOR:CLOSED\n');
    await pump();
    expect(p.history.length, 2);
    p.dispose();
  });

  test('temperature, alarm and limit update from board messages', () async {
    final (p, t) = await setup();
    t.conn.push('TEMP:31.5\nALARM:1\nACK:LIMIT:30\n');
    await pump();
    expect(p.temp, 31.5);
    expect(p.alarm, true);
    expect(p.limit, 30);
    t.conn.push('ALARM:0\n');
    await pump();
    expect(p.alarm, false);
    p.dispose();
  });
}
