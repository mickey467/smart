import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/home_provider.dart';
import '../theme.dart';
import '../widgets/app_card.dart';

class TemperatureSettingsScreen extends StatefulWidget {
  const TemperatureSettingsScreen({super.key});

  @override
  State<TemperatureSettingsScreen> createState() => _TemperatureSettingsScreenState();
}

class _TemperatureSettingsScreenState extends State<TemperatureSettingsScreen> {
  final TextEditingController _ctl = TextEditingController();
  String? _validation;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _submit() {
    final v = int.tryParse(_ctl.text.trim());
    if (v == null) {
      setState(() => _validation = 'Enter a whole number, e.g. 30');
      return;
    }
    if (v < -55 || v > 150) {
      setState(() => _validation = 'The LM35 measures -55 to 150 °C');
      return;
    }
    setState(() => _validation = null);
    FocusScope.of(context).unfocus();
    context.read<HomeProvider>().setLimit(v);
  }

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HomeProvider>();
    final pending = h.isPending('LIMIT');
    final error = h.errorFor('LIMIT');

    late final String statusText;
    late final Color statusColor;
    if (pending) {
      statusText = 'Waiting for the board to acknowledge…';
      statusColor = AppColors.warning;
    } else if (error != null) {
      statusText = error;
      statusColor = AppColors.danger;
    } else if (h.limit != null) {
      statusText = 'Confirmed by the board';
      statusColor = AppColors.success;
    } else {
      statusText = 'No limit confirmed yet';
      statusColor = AppColors.muted;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Temperature settings')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Current limit', style: TextStyle(color: AppColors.muted)),
            const SizedBox(height: 4),
            Text(h.limit == null ? 'Not set' : '${h.limit} °C',
                style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w300)),
            const SizedBox(height: 4),
            Text(statusText, style: TextStyle(color: statusColor, fontSize: 13)),
          ]),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _ctl,
          enabled: h.connected && !pending,
          keyboardType: const TextInputType.numberWithOptions(signed: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^-?\d{0,3}'))],
          decoration: InputDecoration(
            labelText: 'New limit (°C)',
            hintText: 'e.g. 30',
            errorText: _validation,
            suffixText: '°C',
          ),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: (h.connected && !pending) ? _submit : null,
          icon: pending
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.send_rounded),
          label: Text(pending ? 'Sending…' : 'Send limit to board'),
        ),
        if (!h.connected)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text('Connect to the HC-05 to change the limit.', style: TextStyle(color: AppColors.muted)),
          ),
        const SizedBox(height: 16),
        const Text('The board raises an alert when the temperature goes above this limit.',
            style: TextStyle(color: AppColors.muted, fontSize: 12)),
      ]),
    );
  }
}
