import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/door_event.dart';
import '../providers/home_provider.dart';
import '../screens/door_history_screen.dart';
import '../theme.dart';
import 'app_card.dart';

class DoorStatusCard extends StatelessWidget {
  const DoorStatusCard({super.key});

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HomeProvider>();
    final door = h.door;
    final stale = !h.connected;
    final open = door == DoorState.open;
    final color = door == null || stale ? AppColors.muted : (open ? AppColors.warning : AppColors.success);
    final ev = h.lastDoorEvent;

    return AppCard(
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const DoorHistoryScreen())),
      child: Row(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 56,
          height: 56,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.16)),
          child: Icon(open ? Icons.meeting_room_rounded : Icons.door_front_door_rounded, color: color, size: 28),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Door', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(door == null ? 'UNKNOWN' : (open ? 'OPEN' : 'CLOSED'),
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: color)),
            const SizedBox(height: 2),
            Text(
              ev == null
                  ? 'No door events yet'
                  : 'Last: ${ev.state == DoorState.open ? 'opened' : 'closed'} ${DateFormat('d MMM, HH:mm:ss').format(ev.time)}',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            if (stale && door != null)
              const Text('Last known state', style: TextStyle(color: AppColors.warning, fontSize: 12)),
          ]),
        ),
        const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
      ]),
    );
  }
}
