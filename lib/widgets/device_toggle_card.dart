import 'package:flutter/material.dart';

import '../theme.dart';
import 'app_card.dart';

/// Shared look for the lamp and plug cards.
class DeviceToggleCard extends StatelessWidget {
  const DeviceToggleCard({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.value,
    required this.pending,
    required this.error,
    required this.enabled,
    required this.stale,
    required this.onLabel,
    required this.offLabel,
    required this.onChanged,
  });

  final String title;
  final IconData icon;
  final Color color;
  final bool? value;
  final bool pending;
  final String? error;
  final bool enabled;
  final bool stale;
  final String onLabel;
  final String offLabel;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final known = value != null;
    final on = value == true;
    final active = on && !stale;

    return AppCard(
      padding: const EdgeInsets.all(16),
      glow: active ? color : null,
      borderColor: active ? color.withValues(alpha: 0.55) : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? color.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.06),
            ),
            child: Icon(icon, color: active ? color : AppColors.muted),
          ),
          const Spacer(),
          SizedBox(
            width: 60,
            height: 38,
            child: pending
                ? Center(
                    child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: color)))
                : Transform.scale(
                    scale: 1.15,
                    child: Switch(
                      value: on,
                      onChanged: enabled ? onChanged : null,
                      thumbColor: WidgetStateProperty.resolveWith(
                          (s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.muted),
                      trackColor: WidgetStateProperty.resolveWith((s) =>
                          s.contains(WidgetState.selected) ? color : Colors.white.withValues(alpha: 0.1)),
                      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
                    ),
                  ),
          ),
        ]),
        const SizedBox(height: 14),
        Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text(!known ? 'UNKNOWN' : (on ? 'ON' : 'OFF'),
            style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: !known ? AppColors.muted : (active ? color : AppColors.muted))),
        const SizedBox(height: 2),
        Text(
          pending
              ? 'Waiting for board…'
              : !known
                  ? 'No status yet'
                  : (stale ? 'Last known state' : (on ? onLabel : offLabel)),
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        if (error != null) ...[
          const SizedBox(height: 6),
          Text(error!, style: const TextStyle(color: AppColors.danger, fontSize: 12)),
          if (enabled)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 32)),
                onPressed: () => onChanged(!on),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Retry'),
              ),
            ),
        ],
      ]),
    );
  }
}
