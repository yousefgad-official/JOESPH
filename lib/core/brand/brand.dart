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
  static const String appVersion = '0.3.17';
  static const int buildNumber = 23;
  static const String releaseYear = '2026';

  // Typography from the owner's official identity: Montserrat sets Latin and
  // Tajawal sets Arabic. Cairo stays as the fallback and carries the glyphs
  // Tajawal does not, such as the Arabic thousands separator U+066C that a
  // pasted or model-written number can bring with it.
  static const String fontLatin = 'Montserrat';
  static const String fontArabic = 'Tajawal';
  static const List<String> fontFallback = <String>[fontArabic, 'Cairo'];

  // The owner's official palette: Cobalt Blue carries the brand and its
  // actions, Accent Orange marks things without taking the page over, Dark
  // Navy is the ink and the night, and Light Cream is the page. Everything else
  // here is a step of those four.
  static const Color cobalt = Color(0xFF2857EC);
  static const Color orange = Color(0xFFF06647);
  static const Color darkNavyInk = Color(0xFF1C1E25);
  static const Color cream = Color(0xFFF3EFE6);

  static const Color navy = darkNavyInk;
  static const Color midnight = Color(0xFF24262F);
  static const Color royal = cobalt;
  static const Color gold = orange;
  static const Color goldSoft = Color(0xFFFF8A6B);
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color offWhite = cream;
  static const Color lightGray = Color(0xFFE3DDD0);
  static const Color charcoal = Color(0xFF2A2D36);

  // The night reading of the same identity.
  static const Color darkBg = Color(0xFF14161B);
  static const Color darkSurface = Color(0xFF1C1E25);
  static const Color darkElevated = Color(0xFF262932);
  static const Color darkText = Color(0xFFF6F2EA);
  static const Color darkTextSecondary = Color(0xFFA9AEB8);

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
