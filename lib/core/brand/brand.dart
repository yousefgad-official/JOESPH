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
  static const String appVersion = '0.2.3';
  static const int buildNumber = 5;
  static const String releaseYear = '2026';

  // Typography from the brand kit: Montserrat for Latin, Tajawal for Arabic.
  // The fallback list is what lets one family cover both scripts: a glyph
  // Montserrat does not have is looked up in Tajawal before the system font.
  static const String fontLatin = 'Montserrat';
  static const String fontArabic = 'Tajawal';
  /// Cairo last: it carries the characters Tajawal does not, such as the
  /// Arabic thousands separator U+066C that a pasted or model-written number
  /// can bring with it. Tajawal still draws every glyph it has.
  static const List<String> fontFallback = <String>[fontArabic, 'Cairo'];

  // Palette from the brand kit the user supplied.
  //
  // Cobalt is the fill colour: white on it is 5.7:1 and it is 5.7:1 as text on
  // white. The accent orange is a fill and an indicator, not small text: on
  // white it is 3.1:1, so the light theme darkens it to 5.9:1 for words.
  static const Color cobalt = Color(0xFF2857EC);
  static const Color accentOrange = Color(0xFFF06647);
  static const Color orangeDeep = Color(0xFFB33A1E);
  static const Color darkNavy = Color(0xFF1C1E25);
  static const Color cream = Color(0xFFF3EFE6);
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color successGreen = Color(0xFF23865A);
  static const Color warningAmber = Color(0xFFC88724);
  static const Color dangerRed = Color(0xFFC44747);

  // Surface tints inside the navy family, used for dark cards and rails.
  static const Color surfaceDark = Color(0xFF242730);
  static const Color surfaceDarkElevated = Color(0xFF2C303A);

  /// The two colours the mark is drawn with, in the order it draws them.
  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [cobalt, accentOrange],
  );
}
