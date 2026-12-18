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
    required this.accent,
    required this.chartPalette,
    required this.cardBorder,
  });

  final Color success;
  final Color warning;
  final Color danger;
  final Color accent;
  final List<Color> chartPalette;
  final Color cardBorder;

  static const JoesphColors dark = JoesphColors(
    success: Brand.successGreen,
    warning: Brand.warningAmber,
    danger: Brand.dangerRed,
    accent: Brand.accentOrange,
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
    accent: Brand.orangeDeep,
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
    Color? accent,
    List<Color>? chartPalette,
    Color? cardBorder,
  }) {
    return JoesphColors(
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      accent: accent ?? this.accent,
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
      accent: Color.lerp(accent, other.accent, t)!,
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

  static const String fontFamily = Brand.fontLatin;
  static const List<String> fontFallback = Brand.fontFallback;

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: Brand.cobalt,
      onPrimary: Brand.pureWhite,
      primaryContainer: Color(0xFFDDE4FD),
      onPrimaryContainer: Color(0xFF10204F),
      // The accent orange is a fill colour: as text on white it is 3.1:1. In
      // the light theme it is darkened to 5.9:1 for words, and a fill carries
      // the dark navy on top of it (5.3:1).
      secondary: Brand.orangeDeep,
      onSecondary: Brand.pureWhite,
      secondaryContainer: Color(0xFFFBDDD6),
      onSecondaryContainer: Color(0xFF6B2210),
      tertiary: Brand.cobalt,
      onTertiary: Brand.pureWhite,
      error: Brand.dangerRed,
      onError: Brand.pureWhite,
      surface: Brand.pureWhite,
      onSurface: Brand.darkNavy,
      surfaceContainerHighest: Brand.cream,
      onSurfaceVariant: Color(0xFF4A4F5A),
      outline: Color(0xFFCFC9BC),
      outlineVariant: Color(0xFFE7E1D4),
      shadow: Color(0x1A1C1E25),
    );
    return _base(scheme, JoesphColors.light).copyWith(
      scaffoldBackgroundColor: Brand.cream,
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: Brand.cobalt,
      onPrimary: Brand.pureWhite,
      primaryContainer: Color(0xFF1B2A6B),
      onPrimaryContainer: Color(0xFFDDE4FD),
      secondary: Brand.accentOrange,
      onSecondary: Brand.darkNavy,
      secondaryContainer: Color(0xFF3A2A28),
      onSecondaryContainer: Color(0xFFFFD9CF),
      tertiary: Color(0xFF9DB4FF),
      onTertiary: Brand.darkNavy,
      error: Color(0xFFF08A85),
      onError: Brand.darkNavy,
      surface: Brand.surfaceDark,
      onSurface: Brand.pureWhite,
      surfaceContainerHighest: Brand.surfaceDarkElevated,
      onSurfaceVariant: Color(0xFFB9BDC7),
      outline: Color(0xFF44485A),
      outlineVariant: Color(0xFF33374A),
      shadow: Color(0x66000000),
    );
    return _base(scheme, JoesphColors.dark).copyWith(
      scaffoldBackgroundColor: Brand.darkNavy,
    );
  }

  static ThemeData _base(ColorScheme scheme, JoesphColors colors) {
    final isDark = scheme.brightness == Brightness.dark;
    // The accent as a word or an icon: the full orange on a dark surface, the
    // darkened one on a light surface, where 3.1:1 is not readable.
    final accent = isDark ? Brand.accentOrange : Brand.orangeDeep;
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFallback,
      extensions: [colors],
      visualDensity: VisualDensity.standard,
    );

    final textTheme = base.textTheme
        .apply(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFallback,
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
        backgroundColor: isDark ? Brand.darkNavy : Brand.pureWhite,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontSize: 20,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? Brand.surfaceDark : Brand.pureWhite,
        indicatorColor: accent.withValues(alpha: isDark ? 0.22 : 0.18),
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
                ? accent
                : scheme.onSurfaceVariant,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? accent
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: isDark ? Brand.surfaceDark : Brand.pureWhite,
        indicatorColor: accent.withValues(alpha: isDark ? 0.22 : 0.18),
        selectedIconTheme: IconThemeData(color: accent),
        unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
        selectedLabelTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFallback,
          fontWeight: FontWeight.w700,
          color: accent,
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
        fillColor: isDark ? Brand.surfaceDarkElevated : Brand.pureWhite,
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
        focusedBorder: OutlineInputBorder(
          borderRadius: Radii.cardBorder,
          borderSide: BorderSide(color: accent, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: Radii.cardBorder,
          borderSide: BorderSide(color: scheme.error),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: Brand.cobalt,
          foregroundColor: Brand.pureWhite,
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
          foregroundColor: accent,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: isDark ? Brand.surfaceDarkElevated : Brand.cream,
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
        backgroundColor: isDark ? Brand.surfaceDarkElevated : Brand.darkNavy,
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
