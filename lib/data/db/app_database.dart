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
  AppDatabase(super.executor);

  /// Opens the on-device database file. Nothing leaves the device.
  AppDatabase.file() : super(driftDatabase(name: 'joesph'));

  @override
  int get schemaVersion => 22;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      // v2 adds notes, tasks and the calendar. Existing finance data is left
      // exactly as it is.
      // v22 lets a note be locked with a PIN of its own.
      if (from < 22) {
        await m.addColumn(notes, notes.lockHash);
        await m.addColumn(notes, notes.lockSalt);
      }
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
      // v19 gives a note a reminder, shown in the app's calendar.
      if (from < 19) {
        await m.addColumn(notes, notes.reminderAt);
      }
      // v18 lets a note carry its own colour.
      if (from < 18) {
        await m.addColumn(notes, notes.colorHex);
      }
      // v17 gives a note a rich body beside its plain text.
      if (from < 17) {
        await m.addColumn(notes, notes.bodyDelta);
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
    },
    beforeOpen: (details) async {
      // Foreign keys are off by default in SQLite; a ledger needs them on.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
