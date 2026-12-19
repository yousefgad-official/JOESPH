import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/tokens.dart';
import 'app_progress.dart';

/// A column chart. One series, rounded tops, the current bar in the brand
/// colour and the rest in a quiet tint, so the eye lands on today.
class AppBarChart extends StatelessWidget {
  const AppBarChart({
    super.key,
    required this.values,
    this.labels = const [],
    this.height = 132,
    this.highlight,
    this.tone = AppProgressTone.brand,
    this.showValues = false,
  });

  final List<double> values;
  final List<String> labels;
  final double height;
  final int? highlight;
  final AppProgressTone tone;
  final bool showValues;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final maxValue = values.isEmpty
        ? 1.0
        : values.reduce(math.max).clamp(1.0, double.infinity);
    final active = progressColor(tone, c);
    final quiet = active.withValues(alpha: c.isDark ? 0.28 : 0.18);
    final highlightIndex = highlight ?? -1;

    return Column(
      children: [
        SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < values.length; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (showValues)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              values[i].toStringAsFixed(0),
                              style: text.labelSmall?.copyWith(
                                color: c.textTertiary,
                                letterSpacing: 0,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: values[i] / maxValue),
                          duration: Motion.slow,
                          curve: Motion.curve,
                          builder: (context, v, _) => Container(
                            height: math.max(4, (height - 24) * v),
                            decoration: BoxDecoration(
                              color: i == highlightIndex ? active : quiet,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(8),
                                bottom: Radius.circular(3),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (labels.isNotEmpty) ...[
          const SizedBox(height: Space.s),
          Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: Text(
                    labels[i],
                    textAlign: TextAlign.center,
                    style: text.labelSmall?.copyWith(
                      color: i == highlightIndex
                          ? c.textPrimary
                          : c.textTertiary,
                      letterSpacing: 0,
                      fontSize: 10,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// A line chart with a soft fill under it. Used for a balance over time.
class AppLineChart extends StatelessWidget {
  const AppLineChart({
    super.key,
    required this.values,
    this.height = 120,
    this.tone = AppProgressTone.brand,
    this.labels = const [],
    this.showDot = true,
  });

  final List<double> values;
  final double height;
  final AppProgressTone tone;
  final List<String> labels;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final color = progressColor(tone, c);
    // The labels below are laid out in a Row, so they follow the text
    // direction: in Arabic the first label is on the right. Canvas
    // coordinates do not follow it, so the line has to be mirrored by hand
    // or every value is drawn over the wrong month's name.
    final mirrored = Directionality.of(context) == TextDirection.rtl;
    return Column(
      children: [
        SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _LinePainter(
              values: values,
              color: color,
              grid: c.divider,
              dot: showDot,
              mirrored: mirrored,
            ),
          ),
        ),
        if (labels.isNotEmpty) ...[
          const SizedBox(height: Space.s),
          Row(
            children: [
              for (final label in labels)
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: text.labelSmall?.copyWith(
                      color: c.textTertiary,
                      letterSpacing: 0,
                      fontSize: 10,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.values,
    required this.color,
    required this.grid,
    required this.dot,
    required this.mirrored,
  });

  final List<double> values;
  final Color color;
  final Color grid;
  final bool dot;

  /// Whether the first value is drawn at the right edge, to match labels laid
  /// out right to left.
  final bool mirrored;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final min = values.reduce(math.min);
    final max = values.reduce(math.max);
    final span = (max - min).abs() < 0.001 ? 1.0 : (max - min);

    // Two quiet grid lines keep the chart readable without a full grid.
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final f in [0.0, 0.5, 1.0]) {
      final y = size.height * f;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final step = size.width * (i / (values.length - 1));
      final x = mirrored ? size.width - step : step;
      final normalized = (values[i] - min) / span;
      final y = size.height - 8 - normalized * (size.height - 24);
      points.add(Offset(x, y));
    }

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final current = points[i];
      final midX = (prev.dx + current.dx) / 2;
      path.cubicTo(midX, prev.dy, midX, current.dy, current.dx, current.dy);
    }

    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.18), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    if (dot) {
      canvas.drawCircle(points.last, 4.5, Paint()..color = color);
      canvas.drawCircle(points.last, 2, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.values != values || old.mirrored != mirrored;
}

class AppDonutSegment {
  const AppDonutSegment({required this.value, required this.color, this.label});

  final double value;
  final Color color;
  final String? label;
}

/// A donut with a hole big enough for a number in the middle.
class AppDonut extends StatelessWidget {
  const AppDonut({
    super.key,
    required this.segments,
    this.size = 132,
    this.stroke = 18,
    this.child,
  });

  final List<AppDonutSegment> segments;
  final double size;
  final double stroke;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DonutPainter(
          segments: segments,
          stroke: stroke,
          track: c.surfaceAlt,
        ),
        child: Center(child: child),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.segments,
    required this.stroke,
    required this.track,
  });

  final List<AppDonutSegment> segments;
  final double stroke;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = (Offset.zero & size).center;
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final total = segments.fold<double>(0, (sum, s) => sum + s.value);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    if (total <= 0) return;

    var start = -math.pi / 2;
    const gap = 0.035;
    for (final segment in segments) {
      final sweep = (segment.value / total) * 2 * math.pi;
      if (sweep <= gap) continue;
      canvas.drawArc(
        rect,
        start + gap / 2,
        sweep - gap,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..color = segment.color,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.segments != segments;
}

/// A tiny sparkline for a stat tile.
class AppSparkline extends StatelessWidget {
  const AppSparkline({
    super.key,
    required this.values,
    this.color,
    this.width = 64,
    this.height = 24,
  });

  final List<double> values;
  final Color? color;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _LinePainter(
          values: values,
          color: color ?? c.brand,
          grid: Colors.transparent,
          dot: false,
          // A sparkline has no labels, so there is nothing to line up with;
          // it keeps the order it is given.
          mirrored: false,
        ),
      ),
    );
  }
}
