import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/home_provider.dart';
import '../theme.dart';

class AlarmBanner extends StatefulWidget {
  const AlarmBanner({super.key});

  @override
  State<AlarmBanner> createState() => _AlarmBannerState();
}

class _AlarmBannerState extends State<AlarmBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HomeProvider>();
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final a = 0.14 + 0.14 * _c.value;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.danger.withValues(alpha: a),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.danger),
          ),
          child: Row(children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('TEMPERATURE ALERT',
                    style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w800, letterSpacing: 1)),
                const SizedBox(height: 2),
                Text(
                  h.limit == null
                      ? 'Temperature is above the configured limit.'
                      : 'Temperature is above the ${h.limit} °C limit.',
                  style: const TextStyle(fontSize: 13),
                ),
              ]),
            ),
          ]),
        );
      },
    );
  }
}
