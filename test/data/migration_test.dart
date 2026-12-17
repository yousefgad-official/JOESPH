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
    for (final table in [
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

    expect(upgraded.schemaVersion, 11);
  });
}
