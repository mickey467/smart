import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/home_provider.dart';
import '../theme.dart';
import 'app_card.dart';

class TemperatureCard extends StatelessWidget {
  const TemperatureCard({super.key});

  static const double gaugeMin = 0;
  static const double gaugeMax = 50;

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HomeProvider>();
    final live = h.tempLive;
    final alarm = h.connected && h.alarm;
    final t = h.temp;
    final color = !live ? AppColors.muted : (alarm ? AppColors.danger : AppColors.accent);
    final limit = h.limit;

    double frac(double v) => ((v - gaugeMin) / (gaugeMax - gaugeMin)).clamp(0.0, 1.0);

    return AppCard(
      borderColor: alarm ? AppColors.danger.withValues(alpha: 0.7) : null,
      glow: alarm ? AppColors.danger : null,
      child: Column(children: [
        Row(children: [
          Icon(Icons.thermostat_rounded, color: color),
          const SizedBox(width: 8),
          const Text('Temperature', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const Spacer(),
          StatusBadge(live ? 'LIVE' : (t == null ? 'NO DATA' : 'OUTDATED'),
              live ? AppColors.success : AppColors.warning),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          width: 230,
          height: 230,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: t ?? gaugeMin),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => CustomPaint(
              painter: _GaugePainter(
                fraction: t == null ? 0 : frac(v),
                limitFraction: limit == null ? null : frac(limit.toDouble()),
                color: color,
              ),
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(t == null ? '--.-' : t.toStringAsFixed(1),
                      style: TextStyle(
                          fontSize: 54,
                          fontWeight: FontWeight.w300,
                          color: live ? AppColors.text : AppColors.muted)),
                  Text('°C', style: TextStyle(fontSize: 18, color: color, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.speed_rounded, size: 16, color: alarm ? AppColors.danger : AppColors.muted),
          const SizedBox(width: 6),
          Text(limit == null ? 'Limit not set' : 'Limit $limit °C',
              style: TextStyle(color: alarm ? AppColors.danger : AppColors.muted, fontWeight: FontWeight.w600)),
        ]),
        if (!live && t != null && h.tempAt != null) ...[
          const SizedBox(height: 8),
          Text('Not live. Last reading at ${DateFormat('HH:mm:ss').format(h.tempAt!)}',
              style: const TextStyle(color: AppColors.warning, fontSize: 12)),
        ],
        if (limit == null && h.connected) ...[
          const SizedBox(height: 6),
          const Text('Set a limit in Settings to enable alerts.',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
        ],
      ]),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({required this.fraction, required this.limitFraction, required this.color});
  final double fraction;
  final double? limitFraction;
  final Color color;

  static const double _start = math.pi * 0.75;
  static const double _sweep = math.pi * 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2 - 16;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.07);
    canvas.drawArc(rect, _start, _sweep, false, track);

    if (fraction > 0) {
      final value = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: _start,
          endAngle: _start + _sweep,
          colors: [color.withValues(alpha: 0.5), color],
          transform: const GradientRotation(0),
        ).createShader(rect);
      canvas.drawArc(rect, _start, _sweep * fraction, false, value);
    }

    final lf = limitFraction;
    if (lf != null) {
      final a = _start + _sweep * lf;
      final inner = Offset(center.dx + (radius - 16) * math.cos(a), center.dy + (radius - 16) * math.sin(a));
      final outer = Offset(center.dx + (radius + 14) * math.cos(a), center.dy + (radius + 14) * math.sin(a));
      canvas.drawLine(
          inner,
          outer,
          Paint()
            ..color = AppColors.warning
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(covariant _GaugePainter old) =>
      old.fraction != fraction || old.limitFraction != limitFraction || old.color != color;
}
