import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/models/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../db/app_database.dart';

/// Settings live in the same local database as everything else, so a restore
/// brings the app back exactly as the user left it.
class DriftSettingsRepository implements SettingsRepository {
  DriftSettingsRepository(
    this._db, {
    Future<Directory> Function()? supportDirectory,
  }) : _supportDirectory = supportDirectory ?? getApplicationSupportDirectory;

  final AppDatabase _db;

  /// Where the app keeps the copies it makes of picked files. Injected so a
  /// test can point at a temporary folder.
  final Future<Directory> Function() _supportDirectory;

  static const _keyUserName = 'user_name';
  static const _keyLanguage = 'language';
  static const _keyTheme = 'theme';
  static const _keyCurrency = 'currency';
  static const _keyPrayerCity = 'prayer_city';
  static const _keyPrayerLat = 'prayer_latitude';
  static const _keyPrayerLng = 'prayer_longitude';
  static const _keyPrayerMethod = 'prayer_method';
  static const _keyPrayerLocationSource = 'prayer_location_source';
  static const _keyPinHash = 'lock_pin_hash';
  static const _keyPinSalt = 'lock_pin_salt';
  static const _keyTextScale = 'text_scale';
  static const _keyCalendarHijri = 'calendar_hijri';
  static const _keyPrayerReminders = 'prayer_reminders';
  static const _keyAdhkarReminders = 'adhkar_reminders';
  static const _keyBiometric = 'lock_biometric';
  static const _keyAutoBackup = 'auto_backup_enabled';
  static const _keyAutoBackupDays = 'auto_backup_days';
  static const _keyAutoBackupLast = 'auto_backup_last';
  static const _keyAutoBackupPath = 'auto_backup_path';
  static const _keyNotificationPermissionPrompted =
      'notification_permission_prompted';
  static const _keyQuickAdd = 'quick_add_notification';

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
          key: _keyUserName,
          value: settings.userName,
        ),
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
          key: _keyPrayerLocationSource,
          value: settings.prayerLocationSource.name,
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
          key: _keyPrayerReminders,
          value: settings.prayerReminders ? '1' : '0',
        ),
        SettingsEntriesCompanion.insert(
          key: _keyAdhkarReminders,
          value: settings.adhkarReminders ? '1' : '0',
        ),
        SettingsEntriesCompanion.insert(
          key: _keyAutoBackupLast,
          value: settings.lastAutoBackupAt?.toIso8601String() ?? '',
        ),
        SettingsEntriesCompanion.insert(
          key: _keyAutoBackupPath,
          value: settings.autoBackupPath ?? '',
        ),
        SettingsEntriesCompanion.insert(
          key: _keyNotificationPermissionPrompted,
          value: settings.notificationPermissionPrompted ? '1' : '0',
        ),
        SettingsEntriesCompanion.insert(
          key: _keyQuickAdd,
          value: settings.quickAddNotification ? '1' : '0',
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
    // Everything the user recorded, not the four tables the finance screen
    // happens to use: notes, tasks, calendar, media, documents, QR history, the
    // assistant, habits, medications, debts, goals, rules, worship progress and
    // the audit log all go, and so does the assistant's key.
    //
    // Settings rows survive because language, theme and currency are
    // preferences, not records - except the PIN, which is a credential and is
    // removed with the data it protects.
    final settingsTable = _db.settingsEntries.actualTableName;
    final tables = [
      for (final table in _db.allTables)
        if (table.actualTableName != settingsTable) table,
    ];
    await _db.customStatement('PRAGMA foreign_keys = OFF');
    try {
      await _db.transaction(() async {
        // Through drift, not a raw statement: a raw DELETE leaves every open
        // stream on its old rows, so screens kept showing the deleted data.
        for (final table in tables) {
          await _db.delete(table).go();
        }
        // The credentials go with the data: the PIN, and the automatic backup
        // settings. A scheduled backup left switched on would write the empty
        // database over the user's good copies the next time the app opened.
        await (_db.delete(_db.settingsEntries)..where(
              (row) => row.key.isIn([
                _keyPinHash,
                _keyPinSalt,
                _keyAutoBackup,
                _keyAutoBackupDays,
                _keyAutoBackupLast,
                _keyAutoBackupPath,
              ]),
            ))
            .go();
      });
    } finally {
      await _db.customStatement('PRAGMA foreign_keys = ON');
    }
    // The rows are gone, so the copies the app made of the user's files are
    // orphans: nothing points at them and nothing will ever show them again.
    // They are the user's own documents and books, so they go with the rows.
    // Files first would leave rows pointing at nothing; rows first is the safe
    // order, which is why this runs after the transaction has committed.
    await _deleteCopiedFiles();
  }

  /// The two folders the app copies picked files into, under its own storage.
  static const _copiedFolders = ['files', 'books'];

  Future<void> _deleteCopiedFiles() async {
    final Directory support;
    try {
      support = await _supportDirectory();
    } catch (_) {
      // A platform with no application storage has nothing copied to delete.
      return;
    }
    for (final name in _copiedFolders) {
      final folder = Directory('${support.path}${Platform.pathSeparator}$name');
      try {
        if (await folder.exists()) await folder.delete(recursive: true);
      } catch (_) {
        // A file the system refuses to remove is not worth failing a wipe over
        // once the rows are already gone: the records the screens showed are
        // deleted, and the folder is recreated empty on the next import.
      }
    }
  }

  AppSettings _fromRows(List<SettingRow> rows) {
    final map = {for (final row in rows) row.key: row.value};
    final themeName = map[_keyTheme];
    final themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == themeName,
      orElse: () => ThemeMode.dark,
    );
    return AppSettings(
      userName: map[_keyUserName] ?? '',
      languageCode: map[_keyLanguage] ?? 'ar',
      themeMode: themeMode,
      currency: map[_keyCurrency] ?? 'EGP',
      prayerCity: map[_keyPrayerCity] ?? 'المنصورة',
      prayerLatitude: double.tryParse(map[_keyPrayerLat] ?? '') ?? 31.0409,
      prayerLongitude: double.tryParse(map[_keyPrayerLng] ?? '') ?? 31.3785,
      prayerLocationSource: PrayerLocationSource.values.firstWhere(
        (source) => source.name == map[_keyPrayerLocationSource],
        orElse: () => PrayerLocationSource.manual,
      ),
      prayerMethodIndex: int.tryParse(map[_keyPrayerMethod] ?? '') ?? 0,
      pinHash: map[_keyPinHash],
      pinSalt: map[_keyPinSalt],
      textScale: (double.tryParse(map[_keyTextScale] ?? '') ?? 1.0).clamp(
        0.85,
        1.45,
      ),
      calendarHijri: map[_keyCalendarHijri] == '1',
      prayerReminders: map[_keyPrayerReminders] != '0',
      adhkarReminders: map[_keyAdhkarReminders] != '0',
      biometricEnabled: map[_keyBiometric] == '1',
      autoBackupEnabled: map[_keyAutoBackup] == '1',
      autoBackupEveryDays: int.tryParse(map[_keyAutoBackupDays] ?? '') ?? 3,
      lastAutoBackupAt: DateTime.tryParse(map[_keyAutoBackupLast] ?? ''),
      autoBackupPath: (map[_keyAutoBackupPath] ?? '').isEmpty
          ? null
          : map[_keyAutoBackupPath],
      notificationPermissionPrompted:
          map[_keyNotificationPermissionPrompted] == '1',
      // Absent means the user never chose, and the shortcut is the default the
      // owner asked for; only an explicit '0' turns it off.
      quickAddNotification: map[_keyQuickAdd] != '0',
    );
  }
}
