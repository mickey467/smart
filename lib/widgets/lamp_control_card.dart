import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/home_provider.dart';
import '../theme.dart';
import 'device_toggle_card.dart';

class LampControlCard extends StatelessWidget {
  const LampControlCard({super.key});

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HomeProvider>();
    return DeviceToggleCard(
      title: 'Lighting',
      icon: h.lamp == true ? Icons.lightbulb_rounded : Icons.lightbulb_outline_rounded,
      color: AppColors.lamp,
      value: h.lamp,
      pending: h.isPending('LAMP'),
      error: h.errorFor('LAMP'),
      enabled: h.connected,
      stale: !h.connected,
      onLabel: 'Lamp is lit',
      offLabel: 'Lamp is off',
      onChanged: (v) => context.read<HomeProvider>().setLamp(v),
    );
  }
}
