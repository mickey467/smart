import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/device_state.dart';
import '../providers/home_provider.dart';
import '../theme.dart';
import '../widgets/alarm_banner.dart';
import '../widgets/bluetooth_status_indicator.dart';
import '../widgets/door_status_card.dart';
import '../widgets/lamp_control_card.dart';
import '../widgets/plug_control_card.dart';
import '../widgets/temperature_card.dart';
import 'bluetooth_screen.dart';
import 'temperature_settings_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HomeProvider>();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                const _Header(),
                const SizedBox(height: 16),
                if (h.isMock) ...[const _MockBanner(), const SizedBox(height: 12)],
                if (!h.connected) ...[const _OfflineBanner(), const SizedBox(height: 12)],
                if (h.connected && h.alarm) ...[const AlarmBanner(), const SizedBox(height: 12)],
                const TemperatureCard(),
                const SizedBox(height: 14),
                const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: LampControlCard()),
                  SizedBox(width: 14),
                  Expanded(child: PlugControlCard()),
                ]),
                const SizedBox(height: 14),
                const DoorStatusCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      const Expanded(
        child: Text('HOMEFLOW',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: 3, color: AppColors.text)),
      ),
      const BluetoothStatusIndicator(),
      const SizedBox(width: 4),
      IconButton(
        tooltip: 'Temperature settings',
        icon: const Icon(Icons.settings_rounded, color: AppColors.muted),
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const TemperatureSettingsScreen())),
      ),
    ]);
  }
}

class _MockBanner extends StatelessWidget {
  const _MockBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.warning),
      ),
      child: const Row(children: [
        Icon(Icons.science_rounded, color: AppColors.warning, size: 18),
        SizedBox(width: 8),
        Expanded(
          child: Text('MOCK MODE: simulated data, no real hardware',
              style: TextStyle(color: AppColors.warning, fontWeight: FontWeight.w700, fontSize: 12)),
        ),
      ]),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HomeProvider>();
    final busy = h.linkStatus == LinkStatus.connecting || h.reconnecting;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Row(children: [
        busy
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4))
            : const Icon(Icons.bluetooth_disabled_rounded, color: AppColors.warning),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(busy ? 'Connecting to the board…' : 'Not connected',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(h.linkError ?? 'Readings may be outdated. Connect to the HC-05 for live data.',
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ]),
        ),
        if (!busy)
          TextButton(
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => const BluetoothScreen())),
            child: const Text('Connect'),
          ),
      ]),
    );
  }
}
