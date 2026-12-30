import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

// The generated part file refers to the enums used by the columns, so the
// library that owns it has to import them.
import '../../domain/models/account.dart';
import '../../domain/models/document_item.dart';
import '../../domain/models/media_item.dart';
import '../../domain/models/task_item.dart';
import '../../domain/models/category.dart';
import '../../domain/models/txn.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Accounts,
    Categories,
    TxnEntries,
    Budgets,
    SettingsEntries,
    Folders,
    Notes,
    Tags,
    NoteTags,
    Projects,
    TaskEntries,
    Events,
    AdhkarProgress,
    AdhkarFavourites,
    TasbeehStates,
    TasbeehSessions,
    MediaItems,
    Documents,
    QrScans,
    AssistantMessages,
    AssistantConfigs,
    Debts,
    SavingsGoals,
    RecurringRules,
    TxnSplits,
    Habits,
    HabitLogs,
    Medications,
    MedicationLogs,
    AuditEntries,
    Books,
    NoteAttachments,
    NoteTaskLinks,
    NoteVersions,
    CustomAdhkar,
    TasbeehCounters,
    TxnAttachments,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Adds a column only when the table does not already have it.
  ///
  /// A migration that runs twice, or a database whose shape is newer than the
  /// version it claims, must not stop the app from opening: SQLite refuses a
  /// duplicate column and the user is left with a database that will not load.
  Future<void> _addColumnIfMissing(
    Migrator migrator,
    TableInfo<Table, dynamic> table,
    GeneratedColumn<Object> column,
  ) async {
    final rows = await customSelect(
      'PRAGMA table_info(${table.actualTableName})',
    ).get();
    final exists = rows.any((row) => row.read<String>('name') == column.name);
    if (!exists) await migrator.addColumn(table, column);
  }

  AppDatabase(super.executor);

  /// Opens the on-device database file. Nothing leaves the device.
  AppDatabase.file() : super(driftDatabase(name: 'joesph'));

  @override
  int get schemaVersion => 23;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      // v2 adds notes, tasks and the calendar. Existing finance data is left
      // exactly as it is.
      // v21 holds the adhkar the user adds and the counters they put on the
      // tasbeeh.
      if (from < 21) {
        await m.createTable(customAdhkar);
        await m.createTable(tasbeehCounters);
      }
      // v20 keeps the earlier states of a note.
      if (from < 20) {
        await m.createTable(noteVersions);
      }
      // v16 hangs files on a transaction.
      if (from < 16) {
        await m.createTable(txnAttachments);
      }
      // v15 ties a note to the tasks it belongs to.
      if (from < 15) {
        await m.createTable(noteTaskLinks);
      }
      // v14 adds the files hung on a note. A note without them is unchanged.
      if (from < 14) {
        await m.createTable(noteAttachments);
      }
      // v13 adds the reading library: the books the user added from the device.
      if (from < 13) {
        await m.createTable(books);
      }
      if (from < 11) {
        await m.createTable(auditEntries);
      }
      if (from < 10) {
        await m.createTable(medications);
        await m.createTable(medicationLogs);
      }
      if (from < 9) {
        await m.createTable(habits);
        await m.createTable(habitLogs);
      }
      if (from < 8) {
        await m.createTable(debts);
        await m.createTable(savingsGoals);
        await m.createTable(recurringRules);
        await m.createTable(txnSplits);
      }
      if (from < 7) {
        await m.createTable(assistantMessages);
        await m.createTable(assistantConfigs);
      }
      if (from < 6) {
        await m.createTable(qrScans);
      }
      if (from < 5) {
        await m.createTable(documents);
      }
      if (from < 4) {
        await m.createTable(mediaItems);
      }
      if (from < 3) {
        await m.createTable(adhkarProgress);
        await m.createTable(adhkarFavourites);
        await m.createTable(tasbeehStates);
        await m.createTable(tasbeehSessions);
      }
      if (from < 2) {
        await m.createTable(folders);
        await m.createTable(notes);
        await m.createTable(tags);
        await m.createTable(noteTags);
        await m.createTable(projects);
        await m.createTable(taskEntries);
        await m.createTable(events);
      }
      // v12 adds the due day to a recurring rule. It comes after the table is
      // created: a database coming from v1 does not have recurring_rules yet,
      // so adding the column first failed the whole upgrade.
      // Only for a database that already had recurring_rules: createTable
      // above makes the current shape, which includes the column.
      if (from >= 8 && from < 12) {
        await m.addColumn(recurringRules, recurringRules.dueDay);
      }

      // The columns the notes gained, added last for the same reason: a
      // database coming from before the notes table existed gets the current
      // shape from createTable above and needs none of them.
      if (from >= 2) {
        if (from < 17) await _addColumnIfMissing(m, notes, notes.bodyDelta);
        if (from < 18) await _addColumnIfMissing(m, notes, notes.colorHex);
        if (from < 19) await _addColumnIfMissing(m, notes, notes.reminderAt);
        if (from < 22) {
          await _addColumnIfMissing(m, notes, notes.lockHash);
          await _addColumnIfMissing(m, notes, notes.lockSalt);
        }
        if (from < 23) await _addColumnIfMissing(m, notes, notes.coverPath);
      }
    },
    beforeOpen: (details) async {
      // Foreign keys are off by default in SQLite; a ledger needs them on.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
