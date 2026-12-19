import 'package:material_ui/material_ui.dart';

import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';

/// The in-app text size control.
///
/// The slider, the number beside it and the stored value are the same number:
/// [snap] is the only place a value is rounded, so the label can never say
/// something the slider is not showing.
class TextSizeControl extends StatelessWidget {
  const TextSizeControl({
    super.key,
    required this.value,
    required this.onChanged,
  });

  static const double min = 0.85;
  static const double max = 1.45;

  /// Twelve divisions of 5% each, so 100% is one of the stops. With six
  /// divisions the stops were 85, 95, 105 ... and the app's own default of
  /// 100% was not on the slider: settings showed 105% while the app ran at
  /// 100%, and the first touch jumped the value.
  static const int steps = 12;

  final double value;
  final ValueChanged<double> onChanged;

  /// Rounds a raw slider value onto one of the stops.
  static double snap(double raw) {
    final clamped = raw.clamp(min, max);
    final step = (max - min) / steps;
    final index = ((clamped - min) / step).round();
    final snapped = min + index * step;
    return double.parse(snapped.toStringAsFixed(2));
  }

  /// The label reads in the language's own digits: the guard that reads every
  /// string on the settings screen found a Latin 100% beside Arabic copy.
  static String percentLabel(double value, {required bool isArabic}) =>
      '${Numerals.count((value * 100).round(), isArabic: isArabic)}%';

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final shown = snap(value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                strings.t(L.fontSize),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Text(
              percentLabel(shown, isArabic: strings.isArabic),
              textDirection: TextDirection.ltr,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        Slider(
          value: shown,
          min: min,
          max: max,
          divisions: steps,
          label: percentLabel(shown, isArabic: strings.isArabic),
          onChanged: (raw) => onChanged(snap(raw)),
        ),
        Text(
          strings.t(L.fontSizeSample),
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }
}
