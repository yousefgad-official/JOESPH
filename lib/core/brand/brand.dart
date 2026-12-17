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

  /// The same two lines in Arabic. The Arabic interface carries no Latin
  /// wording other than the name itself.
  static const String descriptorAr = 'إدارة حياة شخصية';
  static const String taglineAr = 'رتّب • خطّط • حقّق';

  static String descriptorFor(String languageCode) =>
      languageCode == 'ar' ? descriptorAr : descriptor;

  static String taglineFor(String languageCode) =>
      languageCode == 'ar' ? taglineAr : tagline;
  static const String developerCredit = 'Programmed by Eng. Youssef Gad';
  static const String developerCreditAr = 'برمجة المهندس يوسف جاد';

  // Kept equal to pubspec.yaml by test/brand/version_test.dart.
  static const String appVersion = '0.2.0';
  static const int buildNumber = 2;
  static const String releaseYear = '2026';

  // Brand palette, from the JOESPH brand guidelines v1.0.
  static const Color royalNavy = Color(0xFF101C2B);
  static const Color premiumGold = Color(0xFFD9A441);
  static const Color deepBlue = Color(0xFF263B59);
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color lightGray = Color(0xFFF3F5F8);
  static const Color successGreen = Color(0xFF23865A);
  static const Color warningAmber = Color(0xFFC88724);
  static const Color dangerRed = Color(0xFFC44747);

  // Surface tints inside the navy family, used for dark cards and rails.
  static const Color navyCard = Color(0xFF17273A);
  static const Color navyElevated = Color(0xFF1E3149);
  static const Color goldDeep = Color(0xFF8A6A2A);

  /// Gold gradient used for the wordmark and the primary accent.
  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFE39A), premiumGold, Color(0xFFA96E16)],
  );
}
