enum DoorState { open, closed }

class DoorEvent {
  const DoorEvent({required this.state, required this.time});

  final DoorState state;
  final DateTime time;

  Map<String, dynamic> toJson() => {
        'state': state == DoorState.open ? 'OPEN' : 'CLOSED',
        'ts': time.millisecondsSinceEpoch,
      };

  static DoorEvent? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final s = json['state'];
    final t = json['ts'];
    if (t is! int) return null;
    if (s == 'OPEN') {
      return DoorEvent(state: DoorState.open, time: DateTime.fromMillisecondsSinceEpoch(t));
    }
    if (s == 'CLOSED') {
      return DoorEvent(state: DoorState.closed, time: DateTime.fromMillisecondsSinceEpoch(t));
    }
    return null;
  }
}

/// Produces a [DoorEvent] only on a real state change.
/// The first state seen after (re)connecting is only a baseline and is not logged.
class DoorTracker {
  DoorState? _last;

  DoorState? get last => _last;

  DoorEvent? update(DoorState state, DateTime now) {
    final previous = _last;
    _last = state;
    if (previous == null || previous == state) return null;
    return DoorEvent(state: state, time: now);
  }

  void reset() => _last = null;
}
