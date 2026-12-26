import 'package:material_ui/material_ui.dart';

import '../brand/brand.dart';
import 'app_colors.dart';
import 'tokens.dart';

export 'app_colors.dart';

/// The two themes, built from the same tokens.
///
/// A theme is built for a language, because the type changes with it: Arabic is
/// set in Tajawal, English in Montserrat. Nothing else changes, so the two
/// languages are one design.
class AppTheme {
  const AppTheme._();

  static String fontFamily(String languageCode) =>
      languageCode == 'ar' ? Brand.fontArabic : Brand.fontLatin;

  static ThemeData light({String languageCode = 'ar'}) =>
      _build(JoesphColors.light, languageCode);

  static ThemeData dark({String languageCode = 'ar'}) =>
      _build(JoesphColors.dark, languageCode);

  /// The type scale. Nine steps, no more: a screen that needs a tenth size is
  /// a screen with a hierarchy problem.
  static TextTheme textTheme(String family, JoesphColors c) {
    final isAr = family == Brand.fontArabic;
    // Arabic sits lower on the line than Latin at the same point size, so the
    // line height is opened up a little rather than the size being pushed.
    final lh = isAr ? 1.09 : 1.0;
    TextStyle s(
      double size,
      double height,
      FontWeight weight, {
      double? tracking,
      Color? color,
    }) => TextStyle(
      fontFamily: family,
      fontFamilyFallback: const [Brand.fontArabic, Brand.fontLatin],
      fontSize: size,
      height: (height / size) * lh,
      fontWeight: weight,
      letterSpacing: tracking,
      color: color ?? c.textPrimary,
    );

    return TextTheme(
      displayLarge: s(34, 42, FontWeight.w700),
      displayMedium: s(28, 36, FontWeight.w700),
      displaySmall: s(24, 32, FontWeight.w700),
      headlineLarge: s(24, 32, FontWeight.w700),
      headlineMedium: s(20, 28, FontWeight.w700),
      headlineSmall: s(18, 26, FontWeight.w600),
      titleLarge: s(17, 26, FontWeight.w600),
      titleMedium: s(16, 24, FontWeight.w600),
      titleSmall: s(15, 22, FontWeight.w600),
      bodyLarge: s(15, 24, FontWeight.w400),
      bodyMedium: s(14, 22, FontWeight.w400),
      bodySmall: s(13, 20, FontWeight.w400),
      labelLarge: s(14, 20, FontWeight.w600),
      labelMedium: s(12, 17, FontWeight.w600),
      labelSmall: s(11, 15, FontWeight.w600, tracking: 0.06),
    ).apply(
      bodyColor: c.textPrimary,
      displayColor: c.textPrimary,
      decorationColor: c.textSecondary,
    );
  }

  static ThemeData _build(JoesphColors c, String languageCode) {
    final family = fontFamily(languageCode);
    final text = textTheme(family, c);
    final isDark = c.isDark;

    final scheme = ColorScheme(
      brightness: isDark ? Brightness.dark : Brightness.light,
      primary: c.primary,
      onPrimary: c.onPrimary,
      primaryContainer: c.primarySoft,
      onPrimaryContainer: c.textPrimary,
      secondary: c.brand,
      onSecondary: c.onBrand,
      secondaryContainer: c.brandSoft,
      onSecondaryContainer: c.textPrimary,
      tertiary: c.accent,
      // The accent is gold: white on it reads 1.9, the deep navy 8.7.
      onTertiary: Brand.navy,
      error: c.danger,
      onError: Brand.pureWhite,
      surface: c.surface,
      onSurface: c.textPrimary,
      surfaceContainerHighest: c.surfaceAlt,
      onSurfaceVariant: c.textSecondary,
      outline: c.border,
      outlineVariant: c.divider,
      shadow: c.shadow,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      colorScheme: scheme,
      fontFamily: family,
      fontFamilyFallback: const [Brand.fontArabic, Brand.fontLatin],
      textTheme: text,
      extensions: [c],
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );

    return base.copyWith(
      dividerTheme: DividerThemeData(color: c.divider, thickness: 1, space: 1),
      cardTheme: CardThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        // Card boundaries need enough contrast to remain visible in both
        // themes. The same token also works for focusable control outlines.
        shape: RoundedRectangleBorder(
          borderRadius: Radii.panelBorder,
          side: BorderSide(color: c.border),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
        iconTheme: IconThemeData(color: c.textPrimary, size: 22),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        elevation: 0,
        height: Layout.bottomBarHeight,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelSmall?.copyWith(
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? c.brand
                : c.textTertiary,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 23,
            color: states.contains(WidgetState.selected)
                ? c.brand
                : c.textTertiary,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: c.surface,
        indicatorColor: c.brandSoft,
        selectedIconTheme: IconThemeData(color: c.brand),
        unselectedIconTheme: IconThemeData(color: c.textTertiary),
        selectedLabelTextStyle: text.labelMedium?.copyWith(color: c.brand),
        unselectedLabelTextStyle: text.labelMedium?.copyWith(
          color: c.textSecondary,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceAlt,
        hintStyle: text.bodyMedium?.copyWith(color: c.textTertiary),
        labelStyle: text.bodyMedium?.copyWith(color: c.textSecondary),
        helperStyle: text.bodySmall?.copyWith(color: c.textTertiary),
        errorStyle: text.bodySmall?.copyWith(color: c.danger),
        prefixIconColor: c.textTertiary,
        suffixIconColor: c.textTertiary,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Space.l,
          vertical: Space.m,
        ),
        border: OutlineInputBorder(
          borderRadius: Radii.fieldBorder,
          borderSide: BorderSide(color: c.controlStroke),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: Radii.fieldBorder,
          borderSide: BorderSide(color: c.controlStroke),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: Radii.fieldBorder,
          borderSide: BorderSide(color: c.brand, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: Radii.fieldBorder,
          borderSide: BorderSide(color: c.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: Radii.fieldBorder,
          borderSide: BorderSide(color: c.danger, width: 1.6),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: Radii.fieldBorder,
          borderSide: BorderSide(color: c.divider),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          disabledBackgroundColor: c.primarySoft,
          disabledForegroundColor: c.textDisabled,
          minimumSize: const Size(0, 52),
          textStyle: text.labelLarge?.copyWith(fontSize: 15),
          shape: const RoundedRectangleBorder(borderRadius: Radii.chipBorder),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textPrimary,
          minimumSize: const Size(0, 52),
          side: BorderSide(color: c.controlStroke),
          textStyle: text.labelLarge,
          shape: const RoundedRectangleBorder(borderRadius: Radii.chipBorder),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.brand,
          // Material's default disabled ink is the surface colour at 38%,
          // which on the page reads under 2:1: a grey that looks like a broken
          // label rather than a button waiting for something to do.
          disabledForegroundColor: c.textDisabled,
          textStyle: text.labelLarge,
          shape: const RoundedRectangleBorder(borderRadius: Radii.chipBorder),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: c.textPrimary,
          minimumSize: const Size(Layout.touchTarget, Layout.touchTarget),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surfaceAlt,
        selectedColor: c.primary,
        side: BorderSide(color: c.controlStroke),
        shape: const StadiumBorder(),
        labelStyle: text.labelMedium,
        secondaryLabelStyle: text.labelMedium?.copyWith(color: c.onPrimary),
        padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: 6),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.panelBorder),
        titleTextStyle: text.headlineSmall,
        contentTextStyle: text.bodyMedium?.copyWith(color: c.textSecondary),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: c.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
        ),
        dragHandleColor: c.border,
        showDragHandle: false,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? c.surfaceAlt : Brand.darkNavy,
        contentTextStyle: text.bodyMedium?.copyWith(color: Brand.pureWhite),
        shape: const RoundedRectangleBorder(borderRadius: Radii.smBorder),
        elevation: 0,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.textSecondary,
        textColor: c.textPrimary,
        titleTextStyle: text.titleSmall,
        subtitleTextStyle: text.bodySmall?.copyWith(color: c.textSecondary),
        shape: const RoundedRectangleBorder(borderRadius: Radii.mdBorder),
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.l),
      ),
      // Material's default inactive track is the surface colour at low
      // opacity: #F8F5EE on a white card, 1.06:1. A slider is a control, so
      // its track is held to 3:1 like the ring of a checkbox.
      sliderTheme: SliderThemeData(
        activeTrackColor: c.brand,
        inactiveTrackColor: c.controlStroke,
        thumbColor: c.brand,
        overlayColor: c.brand.withValues(alpha: 0.12),
      ),
      switchTheme: SwitchThemeData(
        // Off, the thumb is the tertiary text tone rather than the surface: on
        // the alt surface a surface-coloured thumb was 1.1:1, so the control
        // read as an empty capsule.
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.onBrand : c.textTertiary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.brand : c.surfaceAlt,
        ),
        // The outline is the whole switch when it is off: the alt surface on
        // the card is 1.06:1, and the hairline 1.28:1. A control needs 3.
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.brand : c.controlStroke,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? c.primary : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(c.onPrimary),
        // The ring says where to tap, so it is held to 3:1, not to the
        // card's hairline.
        side: BorderSide(color: c.controlStroke, width: 1.6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.primary : c.controlStroke,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.brand,
        linearTrackColor: c.surfaceAlt,
        circularTrackColor: Colors.transparent,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: c.textPrimary,
        unselectedLabelColor: c.textTertiary,
        labelStyle: text.labelLarge,
        unselectedLabelStyle: text.labelLarge?.copyWith(
          fontWeight: FontWeight.w500,
        ),
        indicatorColor: c.primary,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: Colors.transparent,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: isDark ? c.surfaceAlt : Brand.darkNavy,
          borderRadius: Radii.xsBorder,
        ),
        textStyle: text.labelSmall?.copyWith(
          color: Brand.pureWhite,
          letterSpacing: 0,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.m,
          vertical: Space.s,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(text.labelMedium),
          side: WidgetStatePropertyAll(BorderSide(color: c.controlStroke)),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
        ),
      ),
      splashColor: c.brand.withValues(alpha: 0.06),
      highlightColor: c.brand.withValues(alpha: 0.04),
    );
  }
}
