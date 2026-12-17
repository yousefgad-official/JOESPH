import 'package:material_ui/material_ui.dart';

/// Everything the user can choose about how the app behaves. Stored locally in
/// the same database as the rest of the data.
class AppSettings {
  const AppSettings({
    this.languageCode = 'ar',
    this.themeMode = ThemeMode.dark,
    this.currency = 'EGP',
    this.onboardingDone = false,
  });

  final String languageCode;
  final ThemeMode themeMode;
  final String currency;
  final bool onboardingDone;

  Locale get locale => Locale(languageCode);

  AppSettings copyWith({
    String? languageCode,
    ThemeMode? themeMode,
    String? currency,
    bool? onboardingDone,
  }) {
    return AppSettings(
      languageCode: languageCode ?? this.languageCode,
      themeMode: themeMode ?? this.themeMode,
      currency: currency ?? this.currency,
      onboardingDone: onboardingDone ?? this.onboardingDone,
    );
  }
}
