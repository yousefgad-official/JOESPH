import 'package:material_ui/material_ui.dart';

import '../brand/brand.dart';


// The dark theme's own set, from the brief the user approved. They live here
// rather than in Brand because they are theme values, not brand marks: the
// light identity is the five brand colours, the dark one is its night reading.
const Color _darkBg = Color(0xFF101827);
const Color _darkSurface = Color(0xFF1C2638);
// Lifted from #4D79FF: on the dark surface the old value read 3.97:1, and the
// white label on it 3.82:1. At this value the brand reaches 5.1:1 on the
// surface, and dark navy on it reaches 5.59:1, so the label goes navy.
const Color _darkPrimary = Color(0xFF6B90FF);
const Color _darkAccent = Color(0xFFFF784F);
const Color _darkText = Color(0xFFF5F7FB);
const Color _successDark = Color(0xFF4CBF95);
const Color _warningDark = Color(0xFFE0A33C);
const Color _dangerDark = Color(0xFFF0766A);

/// Every colour the interface is allowed to use, named by the job it does.
///
/// A widget asks for a role ([surface], [textSecondary], [brand]) and never for
/// a hex value, so the two themes stay one design and the dark theme is not an
/// inversion of the light one.
@immutable
class JoesphColors extends ThemeExtension<JoesphColors> {
  const JoesphColors({
    required this.isDark,
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textDisabled,
    required this.accentInk,
    required this.flowSuccess,
    required this.flowAccent,
    required this.controlStroke,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.brand,
    required this.onBrand,
    required this.brandSoft,
    required this.accent,
    required this.accentSoft,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.chartPalette,
    required this.shadow,
  });

  final bool isDark;

  /// The paper. Cream in light, the deep navy-blue in dark.
  final Color bg;

  /// A card, a sheet, a bar. White in light, the raised slate in dark.
  final Color surface;

  /// A well inside a card: an input, a track, a muted row.
  final Color surfaceAlt;

  final Color border;
  final Color divider;

  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;

  /// The label of a disabled control. It has its own role because a disabled
  /// button is drawn on [primarySoft], and [textTertiary] on that fill reads
  /// 4.43: a label under the 4.5 a line of text needs, even when the control
  /// is off.
  final Color textDisabled;

  /// Inks for a chip drawn on the balance card, which is navy in both themes
  /// with a white 8% overlay behind it. The success and accent inks read 2.25
  /// and 3.26 there; these read 4.47 and 3.98.
  final Color flowSuccess;
  final Color flowAccent;

  /// The accent's ink when it sits on [accentSoft]: the brand orange itself
  /// reads 2.44 there, under both the 4.5 a label needs and the 3 an icon
  /// needs. The brand orange is untouched; this is only the ink on the tint.
  final Color accentInk;

  /// The ring of a checkbox or a radio. Separate from [border]: the hairline
  /// is right for a card edge and wrong for the one control that tells the
  /// user where to tap, which needs 3:1 against the surface behind it.
  final Color controlStroke;

  /// The primary action. Navy in light, cobalt in dark.
  final Color primary;
  final Color onPrimary;
  final Color primarySoft;

  /// The brand. Cobalt, used as a fill, a selected state, a chart series.
  final Color brand;
  final Color onBrand;
  final Color brandSoft;

  /// The accent that marks something alive: a streak, a highlight.
  final Color accent;
  final Color accentSoft;

  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;

  final List<Color> chartPalette;
  final Color shadow;

  // Legacy roles kept so the sections that have not been redesigned yet keep
  // compiling and keep their meaning: gold was the old accent, now the brand.
  Color get gold => brand;
  Color get cardBorder => border;

  static const JoesphColors light = JoesphColors(
    isDark: false,
    bg: Brand.cream,
    surface: Brand.pureWhite,
    surfaceAlt: Color(0xFFF8F5EE),
    border: Color(0xFFE5DFD1),
    divider: Color(0xFFEDE8DC),
    textPrimary: Brand.darkNavy,
    // The design system's secondary ink: 7.82 on white, 6.81 on cream, 7.18
    // on the alt surface. It used to be the same value as textTertiary, so the
    // two levels of the hierarchy were one colour.
    textSecondary: Color(0xFF4E525C),
    // Was #969AA4: 2.82:1 on white and 2.45:1 on cream, which is under the
    // 4.5 a line of text needs. This value reads 5.33 on white, 4.65 on cream
    // and 4.90 on surfaceAlt, so every background it sits on passes.
    textTertiary: Color(0xFF666A74),
    // One step below textTertiary, which reads 4.43 on primarySoft: this value
    // reads 5.00 there, and 6.11 on white and 5.33 on cream.
    textDisabled: Color(0xFF5E626B),
    // 3.98 on white, 3.47 on cream, 3.26 on the alt surface: the hairline
    // #E5DFD1 was 1.33 there.
    controlStroke: Color(0xFF7A8089),
    primary: Brand.darkNavy,
    onPrimary: Brand.pureWhite,
    primarySoft: Color(0xFFECE8DF),
    brand: Brand.cobalt,
    onBrand: Brand.pureWhite,
    brandSoft: Color(0xFFE7EDFD),
    accent: Brand.accentOrange,
    accentSoft: Color(0xFFFDE9E4),
    // 4.97 on the tint and 6.39 on white, for text and icons alike.
    accentInk: Color(0xFFA83A1C),
    flowSuccess: Color(0xFF4CBF95),
    flowAccent: Color(0xFFFF7A57),
    success: Brand.successGreen,
    successSoft: Color(0xFFE2F1EB),
    warning: Brand.warningAmber,
    warningSoft: Color(0xFFFAF0DD),
    danger: Brand.dangerRed,
    dangerSoft: Color(0xFFFBE6E3),
    // Data colours only. Never a text or surface token here: darkNavy as a
    // slice reads as an unset colour on the cream background.
    chartPalette: [
      Brand.cobalt,
      Brand.accentOrange,
      Color(0xFF7A5AA0),
      Brand.successGreen,
      Color(0xFF2E9CA8),
      Color(0xFFB0703C),
    ],
    shadow: Color(0x141C1E25),
  );

  static const JoesphColors dark = JoesphColors(
    isDark: true,
    bg: _darkBg,
    surface: _darkSurface,
    surfaceAlt: Color(0xFF232F45),
    border: Color(0xFF2B3850),
    divider: Color(0xFF263349),
    textPrimary: _darkText,
    textSecondary: Color(0xFFA8B2C4),
    // Was #7C8798: 4.17:1 on the dark surface, under 4.5. This reads 5.39 on
    // the surface, 6.31 on the background and 4.77 on surfaceAlt.
    textTertiary: Color(0xFF8E97A8),
    // 4.79 on the dark primarySoft, 6.16 on the background: the dark theme's
    // tertiary already clears the line, so this role is the same value there.
    textDisabled: Color(0xFF8E97A8),
    // 3.61 on the card, 4.10 on the page, 3.19 on the alt surface: the
    // hairline #2B3850 was 1.29 there.
    controlStroke: Color(0xFF737C8C),
    primary: _darkPrimary,
    // White on #6B90FF is 2.98:1. Dark navy on it is 5.59:1, the same call the
    // comment above this palette already made for onBrand.
    onPrimary: Brand.darkNavy,
    primarySoft: Color(0xFF1E2B47),
    brand: _darkPrimary,
    onBrand: Brand.darkNavy,
    brandSoft: Color(0xFF1B2A4A),
    accent: _darkAccent,
    accentSoft: Color(0xFF3A2620),
    // The brand orange already reads 4.53 on the dark tint.
    accentInk: Brand.accentOrange,
    flowSuccess: Color(0xFF4CBF95),
    flowAccent: Color(0xFFFF7A57),
    success: _successDark,
    successSoft: Color(0xFF16302A),
    warning: _warningDark,
    warningSoft: Color(0xFF392E19),
    danger: _dangerDark,
    dangerSoft: Color(0xFF3A1F1C),
    chartPalette: [
      _darkPrimary,
      _darkAccent,
      Color(0xFF9BB0FF),
      _successDark,
      Color(0xFFB79CE0),
      Color(0xFF5BC6D2),
    ],
    shadow: Color(0x66000000),
  );

  @override
  JoesphColors copyWith({
    bool? isDark,
    Color? bg,
    Color? surface,
    Color? surfaceAlt,
    Color? border,
    Color? divider,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? textDisabled,
    Color? accentInk,
    Color? flowSuccess,
    Color? flowAccent,
    Color? controlStroke,
    Color? primary,
    Color? onPrimary,
    Color? primarySoft,
    Color? brand,
    Color? onBrand,
    Color? brandSoft,
    Color? accent,
    Color? accentSoft,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? danger,
    Color? dangerSoft,
    List<Color>? chartPalette,
    Color? shadow,
  }) {
    return JoesphColors(
      isDark: isDark ?? this.isDark,
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      textDisabled: textDisabled ?? this.textDisabled,
      accentInk: accentInk ?? this.accentInk,
      flowSuccess: flowSuccess ?? this.flowSuccess,
      flowAccent: flowAccent ?? this.flowAccent,
      controlStroke: controlStroke ?? this.controlStroke,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primarySoft: primarySoft ?? this.primarySoft,
      brand: brand ?? this.brand,
      onBrand: onBrand ?? this.onBrand,
      brandSoft: brandSoft ?? this.brandSoft,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      chartPalette: chartPalette ?? this.chartPalette,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  JoesphColors lerp(ThemeExtension<JoesphColors>? other, double t) {
    if (other is! JoesphColors) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return JoesphColors(
      isDark: t < 0.5 ? isDark : other.isDark,
      bg: c(bg, other.bg),
      surface: c(surface, other.surface),
      surfaceAlt: c(surfaceAlt, other.surfaceAlt),
      border: c(border, other.border),
      divider: c(divider, other.divider),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      textTertiary: c(textTertiary, other.textTertiary),
      textDisabled: c(textDisabled, other.textDisabled),
      accentInk: c(accentInk, other.accentInk),
      flowSuccess: c(flowSuccess, other.flowSuccess),
      flowAccent: c(flowAccent, other.flowAccent),
      controlStroke: c(controlStroke, other.controlStroke),
      primary: c(primary, other.primary),
      onPrimary: c(onPrimary, other.onPrimary),
      primarySoft: c(primarySoft, other.primarySoft),
      brand: c(brand, other.brand),
      onBrand: c(onBrand, other.onBrand),
      brandSoft: c(brandSoft, other.brandSoft),
      accent: c(accent, other.accent),
      accentSoft: c(accentSoft, other.accentSoft),
      success: c(success, other.success),
      successSoft: c(successSoft, other.successSoft),
      warning: c(warning, other.warning),
      warningSoft: c(warningSoft, other.warningSoft),
      danger: c(danger, other.danger),
      dangerSoft: c(dangerSoft, other.dangerSoft),
      chartPalette: t < 0.5 ? chartPalette : other.chartPalette,
      shadow: c(shadow, other.shadow),
    );
  }
}

extension JoesphColorsContext on BuildContext {
  JoesphColors get colors =>
      Theme.of(this).extension<JoesphColors>() ?? JoesphColors.light;
}
