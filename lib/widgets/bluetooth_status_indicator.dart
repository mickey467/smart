import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/device_state.dart';
import '../providers/home_provider.dart';
import '../screens/bluetooth_screen.dart';
import '../theme.dart';

class BluetoothStatusIndicator extends StatelessWidget {
  const BluetoothStatusIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HomeProvider>();
    late final Color color;
    late final String label;
    switch (h.linkStatus) {
      case LinkStatus.connected:
        color = AppColors.success;
        label = h.device?.name ?? 'Connected';
      case LinkStatus.connecting:
        color = AppColors.warning;
        label = h.reconnecting ? 'Reconnecting…' : 'Connecting…';
      case LinkStatus.disconnected:
        color = h.reconnecting ? AppColors.warning : AppColors.muted;
        label = h.reconnecting ? 'Reconnecting…' : 'Disconnected';
    }
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BluetoothScreen())),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(h.connected ? Icons.bluetooth_connected_rounded : Icons.bluetooth_rounded, size: 16, color: color),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 120),
            child: Text(label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ]),
      ),
    );
  }
}
