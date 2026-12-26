// The line chart and its labels must agree on which end is the first value.
//
// The labels sit in a Row, so they follow the text direction; the painter
// draws in canvas coordinates, which do not. In Arabic that put the newest
// value over the oldest month's name, and the chart read as data it did not
// hold. This measures the painted peak's position instead of trusting the
// code to look right.
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/theme/app_theme.dart';
import 'package:joesph/design/app_charts.dart';
import 'package:material_ui/material_ui.dart';

/// The x of the highest painted point, as a fraction of the chart's width.
Future<double> _peakX(WidgetTester tester, TextDirection direction) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Directionality(
        textDirection: direction,
        child: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: RepaintBoundary(
                key: key,
                child: AppLineChart(
                  // Only the last value is high, so the peak is unambiguous.
                  values: const [0, 0, 0, 0, 0, 100],
                  labels: const ['a', 'b', 'c', 'd', 'e', 'f'],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  late ui.Image image;
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    image = await boundary.toImage();
  });
  final data = await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
  );
  final bytes = data!;
  final width = image.width;
  final height = image.height;

  // The brand stroke is #2857EC at full opacity; the fill under it is the same
  // colour at 0.18, so only a saturated pixel counts as the line.
  var bestY = height;
  var bestX = 0;
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final i = (y * width + x) * 4;
      final r = bytes.getUint8(i);
      final g = bytes.getUint8(i + 1);
      final b = bytes.getUint8(i + 2);
      final a = bytes.getUint8(i + 3);
      final isLine = a > 200 && b > 150 && r < 120 && g < 130;
      if (isLine && y < bestY) {
        bestY = y;
        bestX = x;
      }
    }
  }
  return bestX / width;
}

void main() {
  testWidgets('in Arabic the newest value sits over the last label', (
    tester,
  ) async {
    final x = await _peakX(tester, TextDirection.rtl);
    // In Arabic the last label is on the left.
    expect(
      x,
      lessThan(0.2),
      reason: 'the peak must be over the last label, at the left in Arabic',
    );
  });

  testWidgets('in English the newest value sits over the last label', (
    tester,
  ) async {
    final x = await _peakX(tester, TextDirection.ltr);
    expect(
      x,
      greaterThan(0.8),
      reason: 'the peak must be over the last label, at the right in English',
    );
  });
}
