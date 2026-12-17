import 'package:material_ui/material_ui.dart';

/// Everything the user can choose about how the app behaves. Stored locally in
/// the same database as the rest of the data.
class AppSettings {
  const AppSettings({
    this.languageCode = 'ar',
    this.themeMode = ThemeMode.dark,
    this.currency = 'EGP',
    this.onboardingDone = false,
    this.prayerCity = 'المنصورة',
    this.prayerLatitude = 31.0409,
    this.prayerLongitude = 31.3785,
    this.prayerMethodIndex = 0,
  });

  final String languageCode;
  final ThemeMode themeMode;
  final String currency;
  final bool onboardingDone;

  /// Where the prayer times are calculated for. Al Mansurah by default, which
  /// is where the app's owner lives; the user can pick another city or enter
  /// coordinates.
  final String prayerCity;
  final double prayerLatitude;
  final double prayerLongitude;

  /// Index into [PrayerMethod.all].
  final int prayerMethodIndex;

  Locale get locale => Locale(languageCode);

  AppSettings copyWith({
    String? languageCode,
    ThemeMode? themeMode,
    String? currency,
    bool? onboardingDone,
    String? prayerCity,
    double? prayerLatitude,
    double? prayerLongitude,
    int? prayerMethodIndex,
  }) {
    return AppSettings(
      languageCode: languageCode ?? this.languageCode,
      themeMode: themeMode ?? this.themeMode,
      currency: currency ?? this.currency,
      onboardingDone: onboardingDone ?? this.onboardingDone,
      prayerCity: prayerCity ?? this.prayerCity,
      prayerLatitude: prayerLatitude ?? this.prayerLatitude,
      prayerLongitude: prayerLongitude ?? this.prayerLongitude,
      prayerMethodIndex: prayerMethodIndex ?? this.prayerMethodIndex,
    );
  }
}
