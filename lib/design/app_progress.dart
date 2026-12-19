import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/tokens.dart';

enum AppProgressTone { brand, accent, success, warning, danger, primary }

Color progressColor(AppProgressTone tone, JoesphColors c) => switch (tone) {
  AppProgressTone.brand => c.brand,
  AppProgressTone.accent => c.accent,
  AppProgressTone.success => c.success,
  AppProgressTone.warning => c.warning,
  AppProgressTone.danger => c.danger,
  AppProgressTone.primary => c.primary,
};

/// A bar that shows how full something is. The track is the well colour, the
/// fill is the brand; it is the only place a rounded 8 px bar appears.
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    super.key,
    required this.value,
    this.tone = AppProgressTone.brand,
    this.height = 8,
    this.background,
  });

  /// 0..1.
  final double value;
  final AppProgressTone tone;
  final double height;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return Semantics(
      value: '${(v * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: Container(
          height: height,
          color: background ?? c.surfaceAlt,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: v,
              child: Container(
                decoration: BoxDecoration(
                  color: progressColor(tone, c),
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A ring. Used for "today's progress" and for a goal's percentage; the value
/// is always repeated as text in the middle, so the ring is never the only way
/// to read the number.
class AppProgressRing extends StatelessWidget {
  const AppProgressRing({
    super.key,
    required this.value,
    this.size = 96,
    this.stroke = 8,
    this.tone = AppProgressTone.brand,
    this.child,
    this.trackColor,
    this.cap = StrokeCap.round,
  });

  final double value;
  final double size;
  final double stroke;
  final AppProgressTone tone;
  final Widget? child;
  final Color? trackColor;
  final StrokeCap cap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return Semantics(
      value: '${(v * 100).round()}%',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(
            value: v,
            stroke: stroke,
            color: progressColor(tone, c),
            track: trackColor ?? c.surfaceAlt,
            cap: cap,
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.value,
    required this.stroke,
    required this.color,
    required this.track,
    required this.cap,
  });

  final double value;
  final double stroke;
  final Color color;
  final Color track;
  final StrokeCap cap;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = (math.min(size.width, size.height) - stroke) / 2;
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawCircle(center, radius, trackPaint);
    if (value <= 0) return;
    final fillPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = cap
      ..color = color;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * value,
      false,
      fillPaint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value ||
      old.color != color ||
      old.track != track ||
      old.stroke != stroke;
}

/// A thin horizontal meter with its label above it, used for budgets.
class AppMeter extends StatelessWidget {
  const AppMeter({
    super.key,
    required this.label,
    required this.valueLabel,
    required this.value,
    this.tone = AppProgressTone.brand,
    this.caption,
  });

  final String label;
  final String valueLabel;
  final double value;
  final AppProgressTone tone;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: text.labelMedium?.copyWith(color: c.textSecondary),
              ),
            ),
            Text(
              valueLabel,
              style: text.labelMedium?.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.s),
        AppProgressBar(value: value, tone: tone),
        if (caption != null) ...[
          const SizedBox(height: 6),
          Text(
            caption!,
            style: text.bodySmall?.copyWith(color: c.textTertiary),
          ),
        ],
      ],
    );
  }
}
