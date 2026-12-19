import 'package:material_ui/material_ui.dart';

import '../../core/format/money.dart';
import '../../core/format/numerals.dart';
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
    final formatted = Money(
      minor,
      currency,
    ).format(withSymbol: withSymbol, signed: signed);
    // An Arabic screen writes its numbers in Arabic-Indic digits, wherever the
    // amount is drawn from. One place, so a new screen cannot forget it.
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return Text(
      Numerals.of(formatted, isArabic: isArabic),
      textDirection: TextDirection.ltr,
      style: (style ?? theme.textTheme.titleMedium)?.copyWith(
        color: color ?? style?.color,
        fontWeight: style?.fontWeight ?? FontWeight.w700,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
