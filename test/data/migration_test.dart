import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/finance_extras.dart';
import 'package:joesph/data/repositories/drift_finance_extras_repository.dart';
import 'package:joesph/domain/models/habit.dart';
import 'package:joesph/data/repositories/drift_habit_repository.dart';
import 'package:joesph/domain/models/medication.dart';
import 'package:joesph/data/repositories/drift_medication_repository.dart';
import 'package:joesph/data/repositories/drift_audit_repository.dart';
import 'package:joesph/data/repositories/drift_document_repository.dart';

/// The app shipped v1 with finance only. v2 adds notes, tasks and the calendar.
/// This test proves the upgrade path keeps the user's money data and adds the
/// new tables, which is the thing a real user would lose if it were wrong.
void main() {
  test('upgrading a v1 database keeps finance rows and adds the v2 tables',
      () async {
    final directory = Directory.systemTemp.createTempSync('joesph_migration');
    final file = File('${directory.path}${Platform.pathSeparator}v1.sqlite');

    final created = DateTime(2026, 12, 1);
    final v2Tables = ['note_tags', 'notes', 'tags', 'folders', 'tasks', 'projects', 'events'];
    final v7Tables = ['assistant_messages', 'assistant_configs'];
    final v6Tables = ['qr_scans'];
    final v5Tables = ['documents'];
    final v4Tables = ['media_items'];
    final v3Tables = [
      'adhkar_progress',
      'adhkar_favourites',
      'tasbeeh_states',
      'tasbeeh_sessions',
    ];
    final v8Tables = [
      'debts',
      'savings_goals',
      'recurring_rules',
      'txn_splits',
    ];
    final v9Tables = ['habits', 'habit_logs'];
    final v10Tables = ['medications', 'medication_logs'];
    final v11Tables = ['audit_entries'];

    // Build a database shaped like v1: finance tables only, marked version 1.
    final v1 = AppDatabase(NativeDatabase(file));
    await DriftAccountRepository(v1).save(
      Account(
        id: 'acc-1',
        name: 'نقدي',
        type: AccountType.cash,
        openingBalanceMinor: 123456,
        currency: 'EGP',
        createdAt: created,
        updatedAt: created,
      ),
    );
    // Every table a later version added has to go, otherwise this is not a v1
    // database and the upgrade runs steps the real one never would.
    for (final table in [
      ...v11Tables,
      ...v10Tables,
      ...v9Tables,
      ...v8Tables,
      ...v7Tables,
      ...v6Tables,
      ...v5Tables,
      ...v4Tables,
      ...v3Tables,
      ...v2Tables,
    ]) {
      await v1.customStatement('DROP TABLE IF EXISTS $table');
    }
    await v1.customStatement('PRAGMA user_version = 1');
    await v1.close();

    // Reopen: drift sees version 1, runs the migration to 2.
    final upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(() async {
      await upgraded.close();
      directory.deleteSync(recursive: true);
    });

    final accounts = await DriftAccountRepository(upgraded).getAccounts();
    expect(accounts.single.id, 'acc-1');
    expect(accounts.single.openingBalanceMinor, 123456);

    // The v2 tables are usable after the upgrade.
    await upgraded.into(upgraded.notes).insert(
      NotesCompanion.insert(
        id: 'note-1',
        createdAt: created,
        updatedAt: created,
      ),
    );
    final notes = await upgraded.select(upgraded.notes).get();
    expect(notes.single.id, 'note-1');

    // The v3 tables (adhkar and tasbeeh) are usable after the same upgrade.
    await upgraded.into(upgraded.adhkarProgress).insert(
      AdhkarProgressCompanion.insert(
        dhikrId: 'm-asbahna',
        day: '2026-12-17',
        count: const Value(1),
        updatedAt: created,
      ),
    );
    final progress = await upgraded.select(upgraded.adhkarProgress).get();
    expect(progress.single.dhikrId, 'm-asbahna');

    // The v8 tables (debts, goals, recurring rules and splits) exist too.
    final extras = DriftFinanceExtrasRepository(upgraded);
    await extras.saveDebt(
      Debt(
        id: 'debt-1',
        name: 'Laptop',
        amountMinor: 500000,
        currency: 'EGP',
        direction: DebtDirection.owedByMe,
        createdAt: created,
        updatedAt: created,
      ),
    );
    final debts = await extras.watchDebts().first;
    expect(debts.single.name, 'Laptop');

    // The v9 tables (habits and their daily log) are there as well.
    final habits = DriftHabitRepository(upgraded);
    await habits.saveHabit(
      Habit(
        id: 'habit-1',
        name: 'قراءة',
        schedule: '1111111',
        createdAt: created,
      ),
    );
    await habits.setDone('habit-1', '2026-12-17', true);
    expect((await habits.watchLogs().first).single.done, isTrue);

    // The v10 tables (medication schedules and dose logs) exist too.
    final meds = DriftMedicationRepository(upgraded);
    await meds.saveMedication(
      Medication(
        id: 'med-1',
        name: 'دواء',
        times: const ['08:00'],
        startDate: created,
        createdAt: created,
      ),
    );
    expect((await meds.watchMedications().first).single.name, 'دواء');

    // The v11 table (the change log) exists too.
    await DriftAuditRepository(upgraded).record('test', 'migration');
    expect((await DriftAuditRepository(upgraded).watchRecent().first).length, 1);

    // The schema has moved past 12 since this test was written; what it is
    // about is the v1 rows surviving, not the number.
    expect(upgraded.schemaVersion, 16);
  });

  test('upgrading v11 to v12 keeps the recurring rule and adds its due day',
      () async {
    final directory = Directory.systemTemp.createTempSync('joesph_v11');
    final file = File('${directory.path}${Platform.pathSeparator}v11.sqlite');

    final created = DateTime(2026, 12, 1);
    final v11 = AppDatabase(NativeDatabase(file));
    await DriftAccountRepository(v11).save(
      Account(
        id: 'acc-1',
        name: 'نقدي',
        type: AccountType.cash,
        openingBalanceMinor: 1000,
        currency: 'EGP',
        createdAt: created,
        updatedAt: created,
      ),
    );
    // Shape recurring_rules the way v11 had it: no due_day column at all.
    await v11.customStatement('DROP TABLE IF EXISTS recurring_rules');
    await v11.customStatement(
      'CREATE TABLE recurring_rules ('
      'id TEXT NOT NULL PRIMARY KEY, '
      'type TEXT NOT NULL, '
      'amount_minor INTEGER NOT NULL, '
      'currency TEXT NOT NULL, '
      'account_id TEXT NOT NULL REFERENCES accounts (id), '
      'category_id TEXT NULL REFERENCES categories (id), '
      'payee TEXT NULL, '
      'frequency TEXT NOT NULL, '
      'next_run_at INTEGER NOT NULL, '
      'active INTEGER NOT NULL DEFAULT 1, '
      'created_at INTEGER NOT NULL)',
    );
    await v11.customStatement(
      "INSERT INTO recurring_rules (id, type, amount_minor, currency, "
      "account_id, frequency, next_run_at, created_at) VALUES "
      "('rule-1', 'expense', 25000, 'EGP', 'acc-1', 'monthly', "
      "${created.millisecondsSinceEpoch ~/ 1000}, ${created.millisecondsSinceEpoch ~/ 1000})",
    );
    await v11.customStatement('PRAGMA user_version = 11');
    await v11.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(() async {
      await upgraded.close();
      directory.deleteSync(recursive: true);
    });

    final rule = (await upgraded.select(upgraded.recurringRules).get()).single;
    expect(rule.id, 'rule-1');
    expect(rule.amountMinor, 25000);
    expect(
      rule.dueDay,
      isNull,
      reason: 'the old rule had no due day, and the upgrade must not invent one',
    );
    expect(upgraded.schemaVersion, 16);
  });

  test('upgrading v12 to v13 adds the reading library and keeps documents',
      () async {
    final directory = Directory.systemTemp.createTempSync('joesph_v12');
    final file = File('${directory.path}${Platform.pathSeparator}v12.sqlite');

    final v12 = AppDatabase(NativeDatabase(file));
    await DriftDocumentRepository(v12).add(
      path: '/data/user/0/app/files/doc-1.pdf',
      title: 'عقد',
      sizeBytes: 4096,
    );
    // Shape it the way v12 was: no books table at all.
    await v12.customStatement('DROP TABLE IF EXISTS books');
    await v12.customStatement('PRAGMA user_version = 12');
    await v12.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(() async {
      await upgraded.close();
      directory.deleteSync(recursive: true);
    });

    // The table v13 promises exists, and the document the user added in v12 is
    // still there with the path the app copied into its own storage.
    await upgraded.customStatement('SELECT COUNT(*) FROM books');
    final document = (await upgraded.select(upgraded.documents).get()).single;
    expect(document.title, 'عقد');
    expect(document.path, '/data/user/0/app/files/doc-1.pdf');
    expect(upgraded.schemaVersion, 16);
  });

  test('upgrading v13 to v14 adds the files a note can carry', () async {
    final directory = Directory.systemTemp.createTempSync('joesph-mig14');
    final file = File('${directory.path}/joesph.sqlite');
    final v13 = AppDatabase(NativeDatabase(file));
    await v13.customStatement('PRAGMA user_version = 13');
    await v13.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(() async {
      await upgraded.close();
      directory.deleteSync(recursive: true);
    });

    // The new table is there and empty: an existing note keeps working and
    // simply has no files on it.
    final rows = await upgraded.select(upgraded.noteAttachments).get();
    expect(rows, isEmpty);
    expect(upgraded.schemaVersion, 16);
  });
}
