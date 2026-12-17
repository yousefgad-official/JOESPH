import 'package:material_ui/material_ui.dart';

import '../brand/brand.dart';
import 'tokens.dart';

/// Semantic colours that are not part of the Material colour scheme.
@immutable
class JoesphColors extends ThemeExtension<JoesphColors> {
  const JoesphColors({
    required this.success,
    required this.warning,
    required this.danger,
    required this.gold,
    required this.chartPalette,
    required this.cardBorder,
  });

  final Color success;
  final Color warning;
  final Color danger;
  final Color gold;
  final List<Color> chartPalette;
  final Color cardBorder;

  static const JoesphColors dark = JoesphColors(
    success: Brand.successGreen,
    warning: Brand.warningAmber,
    danger: Brand.dangerRed,
    gold: Brand.premiumGold,
    cardBorder: Color(0x1FD9A441),
    chartPalette: [
      Color(0xFFD9A441),
      Color(0xFF4E79A7),
      Color(0xFF23865A),
      Color(0xFFC44747),
      Color(0xFF8C6BB1),
      Color(0xFFC88724),
      Color(0xFF2E9CA8),
      Color(0xFFA96E16),
    ],
  );

  static const JoesphColors light = JoesphColors(
    success: Brand.successGreen,
    warning: Color(0xFF8A5C0C),
    danger: Brand.dangerRed,
    gold: Color(0xFF8A6210),
    cardBorder: Color(0x1A101C2B),
    chartPalette: [
      Color(0xFFD9A441),
      Color(0xFF263B59),
      Color(0xFF23865A),
      Color(0xFFC44747),
      Color(0xFF7A5AA0),
      Color(0xFFC88724),
      Color(0xFF2E9CA8),
      Color(0xFFA96E16),
    ],
  );

  @override
  JoesphColors copyWith({
    Color? success,
    Color? warning,
    Color? danger,
    Color? gold,
    List<Color>? chartPalette,
    Color? cardBorder,
  }) {
    return JoesphColors(
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      gold: gold ?? this.gold,
      chartPalette: chartPalette ?? this.chartPalette,
      cardBorder: cardBorder ?? this.cardBorder,
    );
  }

  @override
  JoesphColors lerp(ThemeExtension<JoesphColors>? other, double t) {
    if (other is! JoesphColors) return this;
    return JoesphColors(
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      chartPalette: t < 0.5 ? chartPalette : other.chartPalette,
    );
  }
}

extension JoesphColorsContext on BuildContext {
  JoesphColors get colors =>
      Theme.of(this).extension<JoesphColors>() ?? JoesphColors.light;
}

class AppTheme {
  const AppTheme._();

  static const String fontFamily = 'Cairo';

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: Brand.royalNavy,
      onPrimary: Brand.pureWhite,
      primaryContainer: Color(0xFFE6EAF0),
      onPrimaryContainer: Brand.royalNavy,
      // The brand gold is a fill colour: as text on white it is 2.2:1. In the
      // light theme it is darkened to 5.5:1, and fills carry white text.
      secondary: Color(0xFF8A6210),
      onSecondary: Brand.pureWhite,
      secondaryContainer: Color(0xFFF6E7C6),
      onSecondaryContainer: Color(0xFF5C4310),
      tertiary: Brand.deepBlue,
      onTertiary: Brand.pureWhite,
      error: Brand.dangerRed,
      onError: Brand.pureWhite,
      surface: Brand.pureWhite,
      onSurface: Brand.royalNavy,
      surfaceContainerHighest: Brand.lightGray,
      onSurfaceVariant: Color(0xFF4A5A6E),
      outline: Color(0xFFC9D1DB),
      outlineVariant: Color(0xFFE3E8EF),
      shadow: Color(0x1A101C2B),
    );
    return _base(scheme, JoesphColors.light).copyWith(
      scaffoldBackgroundColor: Brand.lightGray,
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: Brand.premiumGold,
      onPrimary: Brand.royalNavy,
      primaryContainer: Brand.deepBlue,
      onPrimaryContainer: Brand.pureWhite,
      secondary: Brand.premiumGold,
      onSecondary: Brand.royalNavy,
      secondaryContainer: Color(0xFF2A3F5C),
      onSecondaryContainer: Color(0xFFF6E7C6),
      tertiary: Color(0xFF9DB6D6),
      onTertiary: Brand.royalNavy,
      error: Color(0xFFE06A6A),
      onError: Brand.royalNavy,
      surface: Brand.navyCard,
      onSurface: Brand.pureWhite,
      surfaceContainerHighest: Brand.navyElevated,
      onSurfaceVariant: Color(0xFFB6C2D1),
      outline: Color(0xFF3A4E68),
      outlineVariant: Color(0xFF2A3B52),
      shadow: Color(0x66000000),
    );
    return _base(scheme, JoesphColors.dark).copyWith(
      scaffoldBackgroundColor: Brand.royalNavy,
    );
  }

  static ThemeData _base(ColorScheme scheme, JoesphColors colors) {
    final isDark = scheme.brightness == Brightness.dark;
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      extensions: [colors],
      visualDensity: VisualDensity.standard,
    );

    final textTheme = base.textTheme
        .apply(
          fontFamily: fontFamily,
          bodyColor: scheme.onSurface,
          displayColor: scheme.onSurface,
        )
        .copyWith(
          headlineMedium: base.textTheme.headlineMedium?.copyWith(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
          ),
          titleLarge: base.textTheme.titleLarge?.copyWith(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
          ),
          titleMedium: base.textTheme.titleMedium?.copyWith(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
          ),
          labelLarge: base.textTheme.labelLarge?.copyWith(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
          ),
        );

    return base.copyWith(
      textTheme: textTheme,
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.panelBorder,
          side: BorderSide(color: colors.cardBorder),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? Brand.royalNavy : Brand.pureWhite,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontSize: 20,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? Brand.navyCard : Brand.pureWhite,
        indicatorColor: Brand.premiumGold.withValues(alpha: isDark ? 0.22 : 0.18),
        elevation: 0,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: fontFamily,
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? Brand.premiumGold
                : scheme.onSurfaceVariant,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? Brand.premiumGold
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: isDark ? Brand.navyCard : Brand.pureWhite,
        indicatorColor: Brand.premiumGold.withValues(alpha: isDark ? 0.22 : 0.18),
        selectedIconTheme: const IconThemeData(color: Brand.premiumGold),
        unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
        selectedLabelTextStyle: const TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w700,
          color: Brand.premiumGold,
          fontSize: 12,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: scheme.onSurfaceVariant,
          fontSize: 12,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? Brand.navyElevated : Brand.pureWhite,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Space.l,
          vertical: Space.m,
        ),
        border: OutlineInputBorder(
          borderRadius: Radii.cardBorder,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: Radii.cardBorder,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: Radii.cardBorder,
          borderSide: BorderSide(color: Brand.premiumGold, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: Radii.cardBorder,
          borderSide: BorderSide(color: scheme.error),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: Brand.premiumGold,
          foregroundColor: Brand.royalNavy,
          minimumSize: const Size(0, 48),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
          shape: const RoundedRectangleBorder(borderRadius: Radii.cardBorder),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          minimumSize: const Size(0, 48),
          side: BorderSide(color: scheme.outline),
          shape: const RoundedRectangleBorder(borderRadius: Radii.cardBorder),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: Brand.premiumGold,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: isDark ? Brand.navyElevated : Brand.lightGray,
        side: BorderSide(color: colors.cardBorder),
        shape: const RoundedRectangleBorder(borderRadius: Radii.chipBorder),
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        shape: const RoundedRectangleBorder(borderRadius: Radii.panelBorder),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? Brand.navyElevated : Brand.royalNavy,
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: Brand.pureWhite,
        ),
        shape: const RoundedRectangleBorder(borderRadius: Radii.cardBorder),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          textStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontFamily: fontFamily,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: Radii.cardBorder),
          ),
        ),
      ),
    );
  }
}
