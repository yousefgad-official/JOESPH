import '../../domain/budget_alerts.dart';
import '../../domain/repositories/budget_alert_repository.dart';
import '../db/app_database.dart';

class DriftBudgetAlertRepository implements BudgetAlertRepository {
  DriftBudgetAlertRepository(this._db);

  final AppDatabase _db;

  static const String _key = 'budget_alert_state';

  @override
  Future<BudgetAlertState> read({required String periodKey}) async {
    final row = await (_db.select(_db.settingsEntries)
          ..where((table) => table.key.equals(_key)))
        .getSingleOrNull();
    return BudgetAlertState.decode(row?.value, periodKey: periodKey);
  }

  @override
  Future<void> write(BudgetAlertState state) async {
    await _db
        .into(_db.settingsEntries)
        .insertOnConflictUpdate(
          SettingsEntriesCompanion.insert(key: _key, value: state.encode()),
        );
  }
}
