import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/device_state.dart';
import '../providers/home_provider.dart';
import '../services/transport.dart';
import '../theme.dart';
import '../widgets/app_card.dart';

class BluetoothScreen extends StatefulWidget {
  const BluetoothScreen({super.key});

  @override
  State<BluetoothScreen> createState() => _BluetoothScreenState();
}

class _BluetoothScreenState extends State<BluetoothScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<HomeProvider>().refreshAdapter();
    });
  }

  Future<void> _connect(LinkDevice d) async {
    final h = context.read<HomeProvider>();
    final nav = Navigator.of(context);
    final ok = await h.connect(d);
    if (ok && mounted) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HomeProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Bluetooth devices')),
      body: RefreshIndicator(
        onRefresh: h.refreshAdapter,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _StatusCard(h: h),
            const SizedBox(height: 14),
            if (!h.btSupported)
              const _Notice(icon: Icons.error_outline_rounded, title: 'Bluetooth not supported on this phone')
            else if (!h.permissionOk)
              _Notice(
                icon: Icons.lock_outline_rounded,
                title: 'Bluetooth permission denied',
                body: 'HOMEFLOW needs the Nearby devices permission to talk to the HC-05.',
                action: 'Open settings',
                onAction: h.openSettings,
              )
            else if (!h.btEnabled)
              _Notice(
                icon: Icons.bluetooth_disabled_rounded,
                title: 'Bluetooth is turned off',
                action: 'Turn on',
                onAction: h.enableBluetooth,
              ),
            const SizedBox(height: 10),
            const Text('Paired devices', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('Pair the HC-05 once in Android Settings > Bluetooth (PIN 1234 or 0000), then pull down to refresh.',
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 12),
            if (h.devices.isEmpty && h.permissionOk && h.btEnabled)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: Text('No paired devices found', style: TextStyle(color: AppColors.muted))),
              ),
            for (final d in h.devices) _DeviceTile(device: d, onConnect: () => _connect(d)),
            if (kDebugMode) ...[
              const SizedBox(height: 20),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Mock mode (debug builds only)'),
                  subtitle: const Text('Simulated board, no hardware', style: TextStyle(color: AppColors.muted)),
                  value: h.isMock,
                  onChanged: (v) => context.read<HomeProvider>().useMock(v),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.h});
  final HomeProvider h;

  @override
  Widget build(BuildContext context) {
    final connecting = h.linkStatus == LinkStatus.connecting;
    final title = switch (h.linkStatus) {
      LinkStatus.connected => 'Connected to ${h.device?.name ?? 'board'}',
      LinkStatus.connecting => h.reconnecting ? 'Reconnecting…' : 'Connecting…',
      LinkStatus.disconnected => h.reconnecting ? 'Reconnecting…' : 'Disconnected',
    };
    final color = h.connected ? AppColors.success : (connecting || h.reconnecting ? AppColors.warning : AppColors.muted);
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          connecting
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
              : Icon(h.connected ? Icons.bluetooth_connected_rounded : Icons.bluetooth_rounded, color: color),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color))),
        ]),
        if (h.linkError != null) ...[
          const SizedBox(height: 8),
          Text(h.linkError!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
        ],
        const SizedBox(height: 12),
        Row(children: [
          if (h.connected)
            OutlinedButton.icon(
              onPressed: () => context.read<HomeProvider>().disconnect(),
              icon: const Icon(Icons.link_off_rounded),
              label: const Text('Disconnect'),
            )
          else
            FilledButton.icon(
              onPressed: (h.device == null || connecting) ? null : () => context.read<HomeProvider>().reconnect(),
              icon: const Icon(Icons.refresh_rounded),
              label: Text(h.device == null ? 'Reconnect' : 'Reconnect to ${h.device!.name}',
                  overflow: TextOverflow.ellipsis),
            ),
        ]),
      ]),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.title, this.body, this.action, this.onAction});
  final IconData icon;
  final String title;
  final String? body;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.5)),
      ),
      child: Row(children: [
        Icon(icon, color: AppColors.warning),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            if (body != null) Text(body!, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ]),
        ),
        if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
      ]),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({required this.device, required this.onConnect});
  final LinkDevice device;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HomeProvider>();
    final isCurrent = h.device?.address == device.address;
    final connectedHere = isCurrent && h.connected;
    final connectingHere = isCurrent && h.linkStatus == LinkStatus.connecting;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        borderColor: connectedHere ? AppColors.success.withValues(alpha: 0.6) : null,
        child: Row(children: [
          Icon(device.looksLikeHc05 ? Icons.memory_rounded : Icons.bluetooth_rounded,
              color: device.looksLikeHc05 ? AppColors.accent : AppColors.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                    child: Text(device.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                if (device.looksLikeHc05) ...[const SizedBox(width: 8), const StatusBadge('HC-05', AppColors.accent)],
              ]),
              Text(device.address, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ]),
          ),
          if (connectingHere)
            const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
          else if (connectedHere)
            const StatusBadge('CONNECTED', AppColors.success)
          else
            FilledButton(
              onPressed: h.linkStatus == LinkStatus.connecting ? null : onConnect,
              child: const Text('Connect'),
            ),
        ]),
      ),
    );
  }
}
