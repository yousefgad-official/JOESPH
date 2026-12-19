import 'package:material_ui/material_ui.dart';

import '../core/format/money.dart';
import '../core/format/numerals.dart';
import '../core/theme/app_colors.dart';

/// An amount, drawn the way the interface language draws numbers.
///
/// The number itself keeps tabular figures so columns of money line up, and the
/// currency symbol is part of the string so it follows the language's reading
/// direction instead of being pinned to one side.
class AppAmount extends StatelessWidget {
  const AppAmount({
    super.key,
    required this.minor,
    required this.currency,
    this.style,
    this.color,
    this.arabic = true,
    this.signed = false,
    this.withSymbol = true,
    this.maxLines = 1,
  });

  final int minor;
  final String currency;
  final TextStyle? style;
  final Color? color;
  final bool arabic;
  final bool signed;
  final bool withSymbol;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Money(
      minor,
      currency,
    ).format(withSymbol: withSymbol, signed: signed);
    return Text(
      Numerals.of(text, isArabic: arabic),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: (style ?? Theme.of(context).textTheme.titleMedium)?.copyWith(
        color: color ?? c.textPrimary,
        fontWeight: style?.fontWeight ?? FontWeight.w700,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// A plain number with the interface's digits and tabular figures: counts,
/// percentages, hours.
class AppNumber extends StatelessWidget {
  const AppNumber(
    this.value, {
    super.key,
    this.style,
    this.color,
    this.arabic = true,
    this.suffix,
    this.prefix,
  });

  final String value;
  final TextStyle? style;
  final Color? color;
  final bool arabic;
  final String? suffix;
  final String? prefix;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final composed = '${prefix ?? ''}$value${suffix ?? ''}';
    return Text(
      Numerals.of(composed, isArabic: arabic),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: (style ?? Theme.of(context).textTheme.titleMedium)?.copyWith(
        color: color ?? c.textPrimary,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
