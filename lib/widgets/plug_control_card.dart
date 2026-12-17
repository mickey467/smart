import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/home_provider.dart';
import '../theme.dart';
import 'device_toggle_card.dart';

class PlugControlCard extends StatelessWidget {
  const PlugControlCard({super.key});

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HomeProvider>();
    return DeviceToggleCard(
      title: 'Power plug',
      icon: Icons.power_rounded,
      color: AppColors.plug,
      value: h.plug,
      pending: h.isPending('PLUG'),
      error: h.errorFor('PLUG'),
      enabled: h.connected,
      stale: !h.connected,
      onLabel: 'Plug is energized',
      offLabel: 'No power at plug',
      onChanged: (v) => context.read<HomeProvider>().setPlug(v),
    );
  }
}
