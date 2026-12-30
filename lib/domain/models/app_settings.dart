import 'package:material_ui/material_ui.dart';

/// Where the coordinates the prayer times are worked out from came from.
///
/// A manual pick is the user's own choice and always wins; [device] means the
/// point was read once from the phone when the user pressed "use my location".
enum PrayerLocationSource { manual, device }

/// Everything the user can choose about how the app behaves. Stored locally in
/// the same database as the rest of the data.
class AppSettings {
  const AppSettings({
    this.userName = '',
    this.languageCode = 'ar',
    this.themeMode = ThemeMode.dark,
    this.currency = 'EGP',
    this.prayerCity = 'المنصورة',
    this.prayerLatitude = 31.0409,
    this.prayerLongitude = 31.3785,
    this.prayerLocationSource = PrayerLocationSource.manual,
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
    this.quickAddNotification = true,
  });

  /// The name the greeting uses. Empty until the user types one, and the
  /// greeting then stands alone instead of saying "يا".
  final String userName;

  final String languageCode;
  final ThemeMode themeMode;
  final String currency;

  /// Where the prayer times are calculated for. Al Mansurah by default, which
  /// is where the app's owner lives; the user can pick another city or enter
  /// coordinates.
  /// The city name shown on the prayer screen. Empty when the device answered
  /// and the platform could not name the point: the screen then says the name
  /// is unknown and the coordinates still drive the calculation.
  final String prayerCity;
  final double prayerLatitude;
  final double prayerLongitude;

  /// Whether those coordinates came from a city the user picked or from the
  /// device's own position.
  final PrayerLocationSource prayerLocationSource;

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

  /// Keeps a "new note" shortcut in the notification shade. On by default:
  /// the owner asked for a note to start from the notification, and a
  /// shortcut that has to be found in the settings first is not a shortcut.
  final bool quickAddNotification;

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
    String? userName,
    String? languageCode,
    ThemeMode? themeMode,
    String? currency,
    String? prayerCity,
    double? prayerLatitude,
    double? prayerLongitude,
    PrayerLocationSource? prayerLocationSource,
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
    bool? quickAddNotification,
  }) {
    return AppSettings(
      userName: userName ?? this.userName,
      languageCode: languageCode ?? this.languageCode,
      themeMode: themeMode ?? this.themeMode,
      currency: currency ?? this.currency,
      prayerCity: prayerCity ?? this.prayerCity,
      prayerLatitude: prayerLatitude ?? this.prayerLatitude,
      prayerLongitude: prayerLongitude ?? this.prayerLongitude,
      prayerLocationSource:
          prayerLocationSource ?? this.prayerLocationSource,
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
      quickAddNotification: quickAddNotification ?? this.quickAddNotification,
    );
  }
}
