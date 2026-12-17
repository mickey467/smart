import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/door_event.dart';
import '../providers/home_provider.dart';
import '../theme.dart';

class DoorHistoryScreen extends StatefulWidget {
  const DoorHistoryScreen({super.key});

  @override
  State<DoorHistoryScreen> createState() => _DoorHistoryScreenState();
}

class _DoorHistoryScreenState extends State<DoorHistoryScreen> {
  bool _newestFirst = true;

  Future<void> _confirmClear() async {
    final h = context.read<HomeProvider>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear door history?'),
        content: const Text('All saved door events will be permanently deleted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok == true) await h.clearHistory();
  }

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HomeProvider>();
    final events = _newestFirst ? h.history.reversed.toList() : h.history;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Door activity'),
        actions: [
          IconButton(
            tooltip: _newestFirst ? 'Showing newest first' : 'Showing oldest first',
            icon: Icon(_newestFirst ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded),
            onPressed: () => setState(() => _newestFirst = !_newestFirst),
          ),
          IconButton(
            tooltip: 'Clear history',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: events.isEmpty ? null : _confirmClear,
          ),
        ],
      ),
      body: events.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text('No door events recorded yet.\nEvents appear when the door opens or closes while connected.',
                    textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              itemCount: events.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final e = events[i];
                final open = e.state == DoorState.open;
                final color = open ? AppColors.warning : AppColors.success;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.stroke),
                  ),
                  child: Row(children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.16)),
                      child: Icon(open ? Icons.lock_open_rounded : Icons.lock_rounded, color: color),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(open ? 'Door opened' : 'Door closed',
                            style: TextStyle(fontWeight: FontWeight.w700, color: color)),
                        Text(DateFormat('EEE d MMM yyyy').format(e.time),
                            style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                      ]),
                    ),
                    Text(DateFormat('HH:mm:ss').format(e.time),
                        style: const TextStyle(fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()])),
                  ]),
                );
              },
            ),
    );
  }
}
