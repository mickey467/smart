import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../models/device_state.dart';
import '../models/door_event.dart';
import '../services/bluetooth_protocol.dart';
import '../services/bluetooth_service.dart';
import '../services/local_storage_service.dart';
import '../services/mock_transport.dart';
import '../services/transport.dart';

/// Centralised application state. Widgets read from here and call its methods;
/// they never touch the Bluetooth socket.
class HomeProvider extends ChangeNotifier with WidgetsBindingObserver {
  HomeProvider({
    required this.storage,
    required BluetoothTransport realTransport,
    this.commandTimeout = const Duration(seconds: 4),
    this.enableReconnect = true,
  }) : _real = realTransport {
    _bind(BluetoothService(_real));
  }

  final LocalStorageService storage;
  final BluetoothTransport _real;
  final Duration commandTimeout;
  final bool enableReconnect;

  late BluetoothService _service;
  StreamSubscription<BoardMessage>? _msgSub;
  StreamSubscription<LinkEvent>? _evSub;
  Timer? _ticker;
  Timer? _reconnectTimer;
  bool _disposed = false;
  bool _userDisconnected = false;
  int _reconnectAttempt = 0;

  // ---- connection ----
  LinkStatus linkStatus = LinkStatus.disconnected;
  String? linkError;
  LinkDevice? device;
  List<LinkDevice> devices = [];
  bool btSupported = true;
  bool permissionOk = true;
  bool btEnabled = true;
  bool reconnecting = false;

  // ---- board state ----
  bool? lamp;
  bool? plug;
  DoorState? door;
  double? temp;
  DateTime? tempAt;
  int? limit;
  bool alarm = false;
  String? lastMessage;
  DateTime? lastMessageAt;

  // ---- commands ----
  final Map<String, PendingCommand> pending = {};
  final Map<String, String> errors = {};

  // ---- door history ----
  List<DoorEvent> _history = [];
  final DoorTracker _tracker = DoorTracker();

  bool get connected => linkStatus == LinkStatus.connected;
  bool get isMock => _service.transport.isMock;
  List<DoorEvent> get history => List.unmodifiable(_history);
  DoorEvent? get lastDoorEvent => _history.isEmpty ? null : _history.last;
  bool isPending(String key) => pending.containsKey(key);
  String? errorFor(String key) => errors[key];

  /// A reading is "live" only while connected and recently received.
  bool get tempLive =>
      connected && tempAt != null && DateTime.now().difference(tempAt!) <= const Duration(seconds: 4);

  // ------------------------------------------------------------------ init
  Future<void> init() async {
    WidgetsBinding.instance.addObserver(this);
    _history = storage.loadHistory();
    device = storage.loadLastDevice();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_disposed && tempAt != null) notifyListeners();
    });
    await refreshAdapter();
  }

  void _bind(BluetoothService s) {
    _service = s;
    _msgSub = s.messages.listen(_onMessage);
    _evSub = s.events.listen(_onLink);
  }

  Future<void> _unbind() async {
    await _msgSub?.cancel();
    await _evSub?.cancel();
    await _service.dispose();
  }

  // --------------------------------------------------------------- adapter
  Future<void> refreshAdapter() async {
    try {
      btSupported = await _service.transport.isSupported();
      permissionOk = await _service.transport.requestPermission();
      btEnabled = permissionOk ? await _service.transport.isEnabled() : false;
      if (permissionOk && btEnabled) {
        devices = await _service.transport.bondedDevices();
        devices.sort((a, b) {
          if (a.looksLikeHc05 != b.looksLikeHc05) return a.looksLikeHc05 ? -1 : 1;
          return a.name.compareTo(b.name);
        });
      } else {
        devices = [];
      }
    } catch (e) {
      linkError = 'Could not read Bluetooth state: $e';
    }
    _notify();
  }

  Future<void> enableBluetooth() async {
    btEnabled = await _service.transport.enable();
    await refreshAdapter();
  }

  Future<void> openSettings() => _service.transport.openAppSettings();

  // ------------------------------------------------------------ connection
  Future<bool> connect(LinkDevice d) async {
    if (linkStatus == LinkStatus.connecting) return false;
    _userDisconnected = false;
    _reconnectAttempt = 0;
    reconnecting = false;
    _reconnectTimer?.cancel();
    device = d;
    linkError = null;
    if (!permissionOk) {
      linkError = 'Bluetooth permission denied. Grant it in app settings.';
      _notify();
      return false;
    }
    if (!btEnabled) {
      linkError = 'Bluetooth is turned off.';
      _notify();
      return false;
    }
    if (linkStatus == LinkStatus.connected) await _service.disconnect();
    return _service.connect(d);
  }

  Future<void> reconnect() async {
    final d = device;
    if (d == null) return;
    await refreshAdapter();
    await connect(d);
  }

  Future<void> disconnect() async {
    _userDisconnected = true;
    _reconnectTimer?.cancel();
    reconnecting = false;
    await _service.disconnect();
  }

  void _onLink(LinkEvent e) {
    linkStatus = e.status;
    switch (e.status) {
      case LinkStatus.connecting:
        linkError = null;
      case LinkStatus.connected:
        linkError = null;
        _reconnectAttempt = 0;
        reconnecting = false;
        _tracker.reset();
        _clearPending();
        errors.clear();
        final d = device;
        if (d != null && !isMock) storage.saveLastDevice(d);
      case LinkStatus.disconnected:
        if (e.error != null) linkError = e.error;
        _clearPending();
        if (!_userDisconnected && (e.unexpected || _reconnectAttempt > 0)) {
          _scheduleReconnect();
        }
    }
    _notify();
  }

  void _scheduleReconnect() {
    final d = device;
    if (!enableReconnect || d == null || _userDisconnected) return;
    if (_reconnectAttempt >= 3) {
      reconnecting = false;
      linkError = 'Connection lost. Tap Reconnect to try again.';
      return;
    }
    const delays = [2, 5, 10];
    final wait = delays[_reconnectAttempt];
    _reconnectAttempt++;
    reconnecting = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: wait), () {
      if (_disposed || _userDisconnected) return;
      _service.connect(d);
    });
  }

  // ----------------------------------------------------------- app lifecycle
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (connected) {
      requestStatus();
    } else if (!_userDisconnected && device != null && linkStatus == LinkStatus.disconnected) {
      _reconnectAttempt = 0;
      reconnect();
    }
  }

  // --------------------------------------------------------------- commands
  Future<void> requestStatus() async {
    if (connected) await _service.send(Commands.status);
  }

  Future<void> setLamp(bool on) => _sendControl('LAMP', Commands.lamp(on));
  Future<void> setPlug(bool on) => _sendControl('PLUG', Commands.plug(on));
  Future<void> setLimit(int celsius) => _sendControl('LIMIT', Commands.limit(celsius));

  Future<void> _sendControl(String key, String command) async {
    if (pending.containsKey(key)) return; // never stack identical pending commands
    if (!connected) {
      errors[key] = 'Not connected to the board.';
      _notify();
      return;
    }
    errors.remove(key);
    final timer = Timer(commandTimeout, () => _onTimeout(key, command));
    pending[key] = PendingCommand(command, timer, DateTime.now());
    _notify();
    final ok = await _service.send(command);
    if (!ok) {
      pending.remove(key)?.timer.cancel();
      errors[key] = 'Could not send the command.';
      _notify();
    }
  }

  void _onTimeout(String key, String command) {
    final p = pending[key];
    if (p == null || p.command != command) return;
    pending.remove(key);
    errors[key] = 'No response from the board. Retry.';
    _notify();
  }

  void _clearPending() {
    for (final p in pending.values) {
      p.timer.cancel();
    }
    pending.clear();
  }

  // --------------------------------------------------------------- incoming
  void _onMessage(BoardMessage m) {
    final now = DateTime.now();
    lastMessage = m.raw;
    lastMessageAt = now;
    switch (m) {
      case TempMessage(:final celsius):
        temp = celsius;
        tempAt = now;
      case DoorMessage(:final state):
        door = state;
        final ev = _tracker.update(state, now);
        if (ev != null) {
          _history.add(ev);
          if (!isMock) storage.saveHistory(_history);
        }
      case AlarmMessage(:final active):
        alarm = active;
      case KeyValueMessage(:final key, :final value):
        switch (key) {
          case 'LAMP':
            lamp = value == '1';
          case 'PLUG':
            plug = value == '1';
          case 'LIMIT':
            limit = int.tryParse(value);
        }
        final p = pending[key];
        if (p != null && p.command == '$key:$value') {
          p.timer.cancel();
          pending.remove(key);
          errors.remove(key);
        }
    }
    _notify();
  }

  // ---------------------------------------------------------------- history
  Future<void> clearHistory() async {
    _history = [];
    if (!isMock) await storage.clearHistory();
    _notify();
  }

  // ------------------------------------------------------------- mock mode
  /// Mock mode exists in DEBUG builds only; release builds ignore this call.
  Future<void> useMock(bool enabled) async {
    if (!kDebugMode || enabled == isMock) return;
    _userDisconnected = true;
    _reconnectTimer?.cancel();
    await _unbind();
    _bind(BluetoothService(enabled ? MockTransport() : _real));
    linkStatus = LinkStatus.disconnected;
    linkError = null;
    lamp = plug = null;
    door = null;
    temp = null;
    tempAt = null;
    limit = null;
    alarm = false;
    _clearPending();
    errors.clear();
    _tracker.reset();
    _history = enabled ? [] : storage.loadHistory();
    device = enabled ? null : storage.loadLastDevice();
    await refreshAdapter();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _reconnectTimer?.cancel();
    _clearPending();
    _msgSub?.cancel();
    _evSub?.cancel();
    _service.dispose();
    super.dispose();
  }
}
