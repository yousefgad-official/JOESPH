import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Readable text is a requirement, not a taste: body text has to reach 4.5:1
/// against the surface it sits on, in both themes.
double _luminance(Color color) {
  double channel(double value) {
    return value <= 0.03928
        ? value / 12.92
        : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(color.r) +
      0.7152 * channel(color.g) +
      0.0722 * channel(color.b);
}

double _contrast(Color a, Color b) {
  final first = _luminance(a);
  final second = _luminance(b);
  final lighter = math.max(first, second);
  final darker = math.min(first, second);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  for (final entry in {
    'dark': AppTheme.dark(),
    'light': AppTheme.light(),
  }.entries) {
    final theme = entry.value;
    final scheme = theme.colorScheme;
    final pairs = <String, List<Color>>{
      'onSurface on surface': [scheme.onSurface, scheme.surface],
      'onSurfaceVariant on surface': [
        scheme.onSurfaceVariant,
        scheme.surface,
      ],
      'onSurfaceVariant on the page background': [
        scheme.onSurfaceVariant,
        theme.scaffoldBackgroundColor,
      ],
      'secondary on surface': [scheme.secondary, scheme.surface],
      'onSecondary on secondary': [scheme.onSecondary, scheme.secondary],
      'error on surface': [scheme.error, scheme.surface],
    };
    for (final pair in pairs.entries) {
      test('${entry.key}: ${pair.key} reaches 4.5:1', () {
        final ratio = _contrast(pair.value[0], pair.value[1]);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: '${pair.key} is ${ratio.toStringAsFixed(2)}:1',
        );
      });
    }
  }
}
