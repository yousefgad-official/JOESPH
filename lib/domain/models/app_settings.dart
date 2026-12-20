import 'package:material_ui/material_ui.dart';

/// Everything the user can choose about how the app behaves. Stored locally in
/// the same database as the rest of the data.
class AppSettings {
  const AppSettings({
    this.languageCode = 'ar',
    this.themeMode = ThemeMode.dark,
    this.currency = 'EGP',
    this.prayerCity = 'المنصورة',
    this.prayerLatitude = 31.0409,
    this.prayerLongitude = 31.3785,
    this.prayerMethodIndex = 0,
    this.pinHash,
    this.pinSalt,
    this.textScale = 1.0,
    this.calendarHijri = false,
    this.prayerReminders = true,
    this.adhkarReminders = true,
    this.biometricEnabled = false,
    this.autoBackupEnabled = false,
    this.autoBackupEveryDays = 3,
    this.lastAutoBackupAt,
    this.autoBackupPath,
    this.notificationPermissionPrompted = false,
  });

  final String languageCode;
  final ThemeMode themeMode;
  final String currency;

  /// Where the prayer times are calculated for. Al Mansurah by default, which
  /// is where the app's owner lives; the user can pick another city or enter
  /// coordinates.
  final String prayerCity;
  final double prayerLatitude;
  final double prayerLongitude;

  /// Index into [PrayerMethod.all].
  final int prayerMethodIndex;

  /// How much the user enlarges or shrinks the interface text. 1.0 is the
  /// designed size; the range the layouts are tested at is 0.85 to 1.45.
  final double textScale;

  /// Writes an encrypted backup by itself every [autoBackupEveryDays] days.
  final bool autoBackupEnabled;
  final int autoBackupEveryDays;
  final DateTime? lastAutoBackupAt;

  /// Where the automatic backups are written, so the user can find them.
  final String? autoBackupPath;

  /// Whether the first-run explanation for Android notification permission
  /// has already been shown. A declined system prompt is then surfaced by the
  /// persistent settings/banner state instead of being nagged on each launch.
  final bool notificationPermissionPrompted;

  /// Lets the device's fingerprint unlock the app as well as the PIN.
  final bool biometricEnabled;

  /// Shows the Hijri date next to the Gregorian one in the calendar.
  final bool calendarHijri;

  /// A reminder when each prayer time comes in. On by default: the app is
  /// built around the prayer times, and the switch in the settings is how a
  /// user who does not want them turns them off.
  final bool prayerReminders;

  /// A reminder for the morning and the evening adhkar.
  final bool adhkarReminders;

  /// The app lock, stored as a salted hash only. Null means no lock is set.
  final String? pinHash;
  final String? pinSalt;

  bool get hasLock => pinHash != null && pinSalt != null;

  Locale get locale => Locale(languageCode);

  AppSettings copyWith({
    String? languageCode,
    ThemeMode? themeMode,
    String? currency,
    String? prayerCity,
    double? prayerLatitude,
    double? prayerLongitude,
    int? prayerMethodIndex,
    String? pinHash,
    String? pinSalt,
    bool clearLock = false,
    double? textScale,
    bool? calendarHijri,
    bool? prayerReminders,
    bool? adhkarReminders,
    bool? biometricEnabled,
    bool? autoBackupEnabled,
    int? autoBackupEveryDays,
    DateTime? lastAutoBackupAt,
    String? autoBackupPath,
    bool? notificationPermissionPrompted,
  }) {
    return AppSettings(
      languageCode: languageCode ?? this.languageCode,
      themeMode: themeMode ?? this.themeMode,
      currency: currency ?? this.currency,
      prayerCity: prayerCity ?? this.prayerCity,
      prayerLatitude: prayerLatitude ?? this.prayerLatitude,
      prayerLongitude: prayerLongitude ?? this.prayerLongitude,
      prayerMethodIndex: prayerMethodIndex ?? this.prayerMethodIndex,
      pinHash: clearLock ? null : (pinHash ?? this.pinHash),
      pinSalt: clearLock ? null : (pinSalt ?? this.pinSalt),
      textScale: textScale ?? this.textScale,
      calendarHijri: calendarHijri ?? this.calendarHijri,
      prayerReminders: prayerReminders ?? this.prayerReminders,
      adhkarReminders: adhkarReminders ?? this.adhkarReminders,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      autoBackupEnabled: autoBackupEnabled ?? this.autoBackupEnabled,
      autoBackupEveryDays: autoBackupEveryDays ?? this.autoBackupEveryDays,
      lastAutoBackupAt: lastAutoBackupAt ?? this.lastAutoBackupAt,
      autoBackupPath: autoBackupPath ?? this.autoBackupPath,
      notificationPermissionPrompted:
          notificationPermissionPrompted ?? this.notificationPermissionPrompted,
    );
  }
}
