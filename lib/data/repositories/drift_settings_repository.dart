import 'package:material_ui/material_ui.dart';

import '../../domain/models/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../db/app_database.dart';

/// Settings live in the same local database as everything else, so a restore
/// brings the app back exactly as the user left it.
class DriftSettingsRepository implements SettingsRepository {
  DriftSettingsRepository(this._db);

  final AppDatabase _db;

  static const _keyLanguage = 'language';
  static const _keyTheme = 'theme';
  static const _keyCurrency = 'currency';
  static const _keyOnboarding = 'onboarding_done';
  static const _keyPrayerCity = 'prayer_city';
  static const _keyPrayerLat = 'prayer_latitude';
  static const _keyPrayerLng = 'prayer_longitude';
  static const _keyPrayerMethod = 'prayer_method';
  static const _keyPinHash = 'lock_pin_hash';
  static const _keyPinSalt = 'lock_pin_salt';
  static const _keyTextScale = 'text_scale';
  static const _keyCalendarHijri = 'calendar_hijri';
  static const _keyBiometric = 'lock_biometric';
  static const _keyAutoBackup = 'auto_backup_enabled';
  static const _keyAutoBackupDays = 'auto_backup_days';
  static const _keyAutoBackupLast = 'auto_backup_last';
  static const _keyAutoBackupPath = 'auto_backup_path';

  @override
  Stream<AppSettings> watch() {
    final query = _db.select(_db.settingsEntries);
    return query.watch().map(_fromRows);
  }

  @override
  Future<AppSettings> read() async {
    final rows = await _db.select(_db.settingsEntries).get();
    return _fromRows(rows);
  }

  @override
  Future<void> write(AppSettings settings) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.settingsEntries, [
        SettingsEntriesCompanion.insert(
          key: _keyLanguage,
          value: settings.languageCode,
        ),
        SettingsEntriesCompanion.insert(
          key: _keyTheme,
          value: settings.themeMode.name,
        ),
        SettingsEntriesCompanion.insert(
          key: _keyCurrency,
          value: settings.currency,
        ),
        SettingsEntriesCompanion.insert(
          key: _keyOnboarding,
          value: settings.onboardingDone ? '1' : '0',
        ),
        SettingsEntriesCompanion.insert(
          key: _keyPrayerCity,
          value: settings.prayerCity,
        ),
        SettingsEntriesCompanion.insert(
          key: _keyPrayerLat,
          value: settings.prayerLatitude.toString(),
        ),
        SettingsEntriesCompanion.insert(
          key: _keyPrayerLng,
          value: settings.prayerLongitude.toString(),
        ),
        SettingsEntriesCompanion.insert(
          key: _keyPrayerMethod,
          value: settings.prayerMethodIndex.toString(),
        ),
        SettingsEntriesCompanion.insert(
          key: _keyTextScale,
          value: settings.textScale.toString(),
        ),
        SettingsEntriesCompanion.insert(
          key: _keyCalendarHijri,
          value: settings.calendarHijri ? '1' : '0',
        ),
        SettingsEntriesCompanion.insert(
          key: _keyBiometric,
          value: settings.biometricEnabled ? '1' : '0',
        ),
        SettingsEntriesCompanion.insert(
          key: _keyAutoBackup,
          value: settings.autoBackupEnabled ? '1' : '0',
        ),
        SettingsEntriesCompanion.insert(
          key: _keyAutoBackupDays,
          value: settings.autoBackupEveryDays.toString(),
        ),
        SettingsEntriesCompanion.insert(
          key: _keyAutoBackupLast,
          value: settings.lastAutoBackupAt?.toIso8601String() ?? '',
        ),
        SettingsEntriesCompanion.insert(
          key: _keyAutoBackupPath,
          value: settings.autoBackupPath ?? '',
        ),
        if (settings.pinHash != null && settings.pinSalt != null) ...[
          SettingsEntriesCompanion.insert(
            key: _keyPinHash,
            value: settings.pinHash!,
          ),
          SettingsEntriesCompanion.insert(
            key: _keyPinSalt,
            value: settings.pinSalt!,
          ),
        ],
      ]);
    });
  }

  @override
  Future<void> deleteAllData() async {
    await _db.transaction(() async {
      await _db.delete(_db.txnEntries).go();
      await _db.delete(_db.budgets).go();
      await _db.delete(_db.accounts).go();
      await _db.delete(_db.categories).go();
    });
  }

  AppSettings _fromRows(List<SettingRow> rows) {
    final map = {for (final row in rows) row.key: row.value};
    final themeName = map[_keyTheme];
    final themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == themeName,
      orElse: () => ThemeMode.dark,
    );
    return AppSettings(
      languageCode: map[_keyLanguage] ?? 'ar',
      themeMode: themeMode,
      currency: map[_keyCurrency] ?? 'EGP',
      onboardingDone: map[_keyOnboarding] == '1',
      prayerCity: map[_keyPrayerCity] ?? 'المنصورة',
      prayerLatitude:
          double.tryParse(map[_keyPrayerLat] ?? '') ?? 31.0409,
      prayerLongitude:
          double.tryParse(map[_keyPrayerLng] ?? '') ?? 31.3785,
      prayerMethodIndex: int.tryParse(map[_keyPrayerMethod] ?? '') ?? 0,
      pinHash: map[_keyPinHash],
      pinSalt: map[_keyPinSalt],
      textScale: (double.tryParse(map[_keyTextScale] ?? '') ?? 1.0).clamp(
        0.85,
        1.45,
      ),
      calendarHijri: map[_keyCalendarHijri] == '1',
      biometricEnabled: map[_keyBiometric] == '1',
      autoBackupEnabled: map[_keyAutoBackup] == '1',
      autoBackupEveryDays:
          int.tryParse(map[_keyAutoBackupDays] ?? '') ?? 3,
      lastAutoBackupAt: DateTime.tryParse(map[_keyAutoBackupLast] ?? ''),
      autoBackupPath: (map[_keyAutoBackupPath] ?? '').isEmpty
          ? null
          : map[_keyAutoBackupPath],
    );
  }
}
