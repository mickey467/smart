import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/door_event.dart';
import 'transport.dart';

class LocalStorageService {
  LocalStorageService(this._prefs);
  final SharedPreferences _prefs;

  static const _historyKey = 'door_history_v1';
  static const _deviceKey = 'last_device_v1';
  static const maxEvents = 1000;

  static Future<LocalStorageService> create() async =>
      LocalStorageService(await SharedPreferences.getInstance());

  List<DoorEvent> loadHistory() {
    final raw = _prefs.getString(_historyKey);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return [];
      final events = list.map(DoorEvent.tryFromJson).whereType<DoorEvent>().toList();
      events.sort((a, b) => a.time.compareTo(b.time));
      return events;
    } catch (_) {
      return [];
    }
  }

  Future<void> saveHistory(List<DoorEvent> events) async {
    final trimmed = events.length > maxEvents ? events.sublist(events.length - maxEvents) : events;
    await _prefs.setString(_historyKey, jsonEncode(trimmed.map((e) => e.toJson()).toList()));
  }

  Future<void> clearHistory() async => _prefs.remove(_historyKey);

  LinkDevice? loadLastDevice() {
    final raw = _prefs.getString(_deviceKey);
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return LinkDevice(m['name'] as String, m['address'] as String);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveLastDevice(LinkDevice d) async =>
      _prefs.setString(_deviceKey, jsonEncode({'name': d.name, 'address': d.address}));
}
