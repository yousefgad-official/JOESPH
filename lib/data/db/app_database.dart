import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

// The generated part file refers to the enums used by the columns, so the
// library that owns it has to import them.
import '../../domain/models/account.dart';
import '../../domain/models/category.dart';
import '../../domain/models/txn.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [Accounts, Categories, TxnEntries, Budgets, SettingsEntries],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Opens the on-device database file. Nothing leaves the device.
  AppDatabase.file() : super(driftDatabase(name: 'joesph'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    beforeOpen: (details) async {
      // Foreign keys are off by default in SQLite; a ledger needs them on.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
