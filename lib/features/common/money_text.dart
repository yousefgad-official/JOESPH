import 'package:material_ui/material_ui.dart';

import '../../core/format/numerals.dart';

import '../../core/format/money.dart';
import '../../core/theme/app_theme.dart';

/// Renders an amount in the current currency, coloured by meaning.
class MoneyText extends StatelessWidget {
  const MoneyText({
    super.key,
    required this.minor,
    required this.currency,
    this.style,
    this.colorBySign = false,
    this.withSymbol = true,
    this.signed = false,
  });

  final int minor;
  final String currency;
  final TextStyle? style;
  final bool colorBySign;
  final bool withSymbol;
  final bool signed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    Color? color;
    if (colorBySign) {
      if (minor > 0) {
        color = colors.success;
      } else if (minor < 0) {
        color = colors.danger;
      }
    }
    return Text(
      Numerals.of(
        Money(minor, currency).format(withSymbol: withSymbol, signed: signed),
        isArabic: Directionality.of(context) == TextDirection.rtl,
      ),
      textDirection: TextDirection.ltr,
      style: (style ?? theme.textTheme.titleMedium)?.copyWith(
        color: color ?? style?.color,
        fontWeight: style?.fontWeight ?? FontWeight.w700,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
