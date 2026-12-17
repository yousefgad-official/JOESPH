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
    );
  }
}
