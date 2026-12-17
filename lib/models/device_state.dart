import 'dart:async';

enum LinkStatus { disconnected, connecting, connected }

class PendingCommand {
  PendingCommand(this.command, this.timer, this.sentAt);

  final String command; // e.g. LAMP:1
  final Timer timer;
  final DateTime sentAt;
}
