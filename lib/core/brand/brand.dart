import 'package:material_ui/material_ui.dart';

/// The JOESPH identity, defined once.
///
/// [name], [descriptor] and [developerCredit] are the user's own wording. They
/// appear verbatim on the splash screen, the About screen and the footer of
/// anything the app prints or exports to PDF. Change them here and nowhere else.
class Brand {
  const Brand._();

  static const String name = 'JOESPH';
  static const String descriptor = 'PERSONAL LIFE MANAGEMENT';
  static const String tagline = 'Organize • Plan • Achieve';

  /// The descriptor is part of the logo lockup, so it stays in Latin letters in
  /// both interfaces, exactly as the artwork draws it. Only the tagline is
  /// Arabic.
  static const String taglineAr = 'رتّب • خطّط • حقّق';

  static String descriptorFor(String languageCode) => descriptor;

  static String taglineFor(String languageCode) =>
      languageCode == 'ar' ? taglineAr : tagline;

  static const String developerCredit = 'Programmed by Eng. Youssef Gad';
  static const String developerCreditAr = 'برمجة المهندس يوسف جاد';

  // Kept equal to pubspec.yaml by test/brand/version_test.dart.
  static const String appVersion = '0.3.0';
  static const int buildNumber = 6;
  static const String releaseYear = '2026';

  // Typography from the identity brief of 2026-12-26: Inter sets Latin and
  // IBM Plex Sans Arabic sets Arabic. Cairo is the fallback and carries the
  // glyphs Plex does not, such as the Arabic thousands separator U+066C that a
  // pasted or model-written number can bring with it.
  static const String fontLatin = 'Inter';
  static const String fontArabic = 'IBMPlexSansArabic';
  static const List<String> fontFallback = <String>[fontArabic, 'Cairo'];

  // The palette from the identity brief: a deep navy that carries the brand, a
  // royal blue for actions, and a gold that marks things without ever taking
  // the page over. Light and dark are designed against these same eight values
  // so the two themes are one identity.
  static const Color navy = Color(0xFF101B35);
  static const Color midnight = Color(0xFF172544);
  static const Color royal = Color(0xFF3157A4);
  static const Color gold = Color(0xFFD6B56D);
  static const Color goldSoft = Color(0xFFE7CC91);
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color offWhite = Color(0xFFF5F6F9);
  static const Color lightGray = Color(0xFFE8EBF0);
  static const Color charcoal = Color(0xFF252B38);

  // The night reading of the same identity.
  static const Color darkBg = Color(0xFF0C1220);
  static const Color darkSurface = Color(0xFF151E30);
  static const Color darkElevated = Color(0xFF1C2940);
  static const Color darkText = Color(0xFFF5F7FC);
  static const Color darkTextSecondary = Color(0xFFA6B0C2);

  /// The fixed ink the mark and the balance card are drawn on, in both themes.
  static const Color darkNavy = navy;

  static const Color successGreen = Color(0xFF1E7A54);
  static const Color warningAmber = Color(0xFF8A5F12);
  static const Color dangerRed = Color(0xFFB3383F);

  // Surface tints inside the navy family, used for dark cards and rails.
  static const Color surfaceDark = midnight;
  static const Color surfaceDarkElevated = darkElevated;

  /// The gold the identity marks itself with, as a gradient from the soft to
  /// the deep tone. Used by the mark, the splash and the QR card.
  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [goldSoft, gold],
  );
}
