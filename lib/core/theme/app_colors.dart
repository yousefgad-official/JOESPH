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
    // Off white is the paper and white is the card: the separation between a
    // card and the page is the point of the two values, so they are not the
    // same colour.
    bg: Brand.offWhite,
    surface: Brand.pureWhite,
    surfaceAlt: Color(0xFFEDF0F5),
    // 3.05:1 on white and 2.9 on the page well: a card edge is a control's
    // outline, so it is held to 3, not to the 1.2 a decorative hairline gets.
    border: Color(0xFF7A8394),
    divider: Color(0xFFE3E7EE),
    textPrimary: Brand.charcoal,
    // 7.94 on white, 7.35 on the page, 6.95 on the well.
    textSecondary: Color(0xFF4A5162),
    // 5.76 on white, 5.33 on the page, 5.04 on the well.
    textTertiary: Color(0xFF5F6675),
    // 5.06 on primarySoft and 6.16 on white: a disabled label still reads.
    textDisabled: Color(0xFF5A6170),
    // 4.83 on white and 4.47 on the page, for the ring of a checkbox.
    controlStroke: Color(0xFF6B7280),
    primary: Brand.navy,
    onPrimary: Brand.pureWhite,
    primarySoft: Color(0xFFE3E8F2),
    brand: Brand.royal,
    onBrand: Brand.pureWhite,
    brandSoft: Color(0xFFE6ECF7),
    // Gold is an indicator and a fill, never small text on white: as words it
    // reads 2.0. accentInk is the same hue taken dark enough to be read.
    accent: Brand.gold,
    accentSoft: Color(0xFFF4EBD8),
    accentInk: Color(0xFF7A5C15),
    // On the navy balance card: 7.59 and 8.77 against its lifted surface.
    flowSuccess: Color(0xFF7FD1AE),
    flowAccent: Brand.goldSoft,
    success: Brand.successGreen,
    successSoft: Color(0xFFE3F1EA),
    warning: Brand.warningAmber,
    warningSoft: Color(0xFFF7EEDC),
    danger: Brand.dangerRed,
    dangerSoft: Color(0xFFF8E5E6),
    // Data colours only. The royal leads and the gold follows it: a slice in
    // the page colour reads as an unset series, so navy is never first.
    chartPalette: [
      Brand.royal,
      Brand.gold,
      Color(0xFF6C86C7),
      Brand.successGreen,
      Color(0xFF2E8B8B),
      Color(0xFFA8794F),
    ],
    shadow: Color(0x14101B35),
  );

  static const JoesphColors dark = JoesphColors(
    isDark: true,
    bg: Brand.darkBg,
    surface: Brand.darkSurface,
    surfaceAlt: Brand.darkElevated,
    border: Color(0xFF6B7891),
    divider: Color(0xFF223047),
    textPrimary: Brand.darkText,
    textSecondary: Brand.darkTextSecondary,
    // 6.38 on the card, 7.16 on the page, 5.58 on the raised surface.
    textTertiary: Color(0xFF95A1B5),
    // 4.71 on the dark primarySoft.
    textDisabled: Color(0xFF8C97AB),
    // 3.86 on the card and 4.33 on the page: the ring is a control, not text.
    controlStroke: Color(0xFF6E7A92),
    // The royal blue lifted until white on it reads 4.81.
    primary: Color(0xFF4A6FC4),
    onPrimary: Brand.pureWhite,
    primarySoft: Color(0xFF1E2C4A),
    // The royal lifted again, as an ink: 6.90 on the card, 7.75 on the page.
    brand: Color(0xFF8AA6E8),
    onBrand: Brand.darkBg,
    brandSoft: Color(0xFF1B2942),
    accent: Brand.gold,
    accentSoft: Color(0xFF2A2416),
    // The soft gold reads 9.87 on the dark tint.
    accentInk: Brand.goldSoft,
    flowSuccess: Color(0xFF7FD1AE),
    flowAccent: Brand.goldSoft,
    success: Color(0xFF4FBF95),
    successSoft: Color(0xFF16302A),
    warning: Color(0xFFE0B05C),
    warningSoft: Color(0xFF392E19),
    danger: Color(0xFFF0766A),
    dangerSoft: Color(0xFF3A1F1C),
    chartPalette: [
      Brand.gold,
      Color(0xFF8AA6E8),
      Color(0xFF4FBF95),
      Color(0xFFC79BE0),
      Color(0xFF5BC6D2),
      Color(0xFFD98A6A),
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
