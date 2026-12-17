import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_audit_repository.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_note_repository.dart';
import 'package:joesph/data/repositories/drift_qr_repository.dart';
import 'package:joesph/data/repositories/drift_settings_repository.dart';
import 'package:joesph/data/repositories/drift_task_repository.dart';
import 'package:joesph/data/repositories/drift_transaction_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:joesph/domain/models/note.dart';
import 'package:joesph/domain/models/task_item.dart';
import 'package:joesph/domain/models/txn.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

/// "Delete all data" has to mean all of it.
///
/// The confirm dialog promises that everything the user recorded is gone. This
/// seeds one row into the sections that are not finance, deletes everything,
/// and then asks every table in the database whether it is empty - so a new
/// table cannot quietly escape the sweep.
void main() {
  late AppDatabase db;
  late DriftSettingsRepository settings;

  final at = DateTime(2026, 12, 1, 9);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    settings = DriftSettingsRepository(db);
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> seed() async {
    await DriftAccountRepository(db).save(
      Account(
        id: 'acc-1',
        name: 'المحفظة',
        type: AccountType.cash,
        openingBalanceMinor: 100000,
        currency: 'EGP',
        createdAt: at,
        updatedAt: at,
      ),
    );
    await DriftTransactionRepository(db).save(
      Txn(
        id: 'txn-1',
        type: TxnType.expense,
        amountMinor: 2500,
        currency: 'EGP',
        occurredAt: at,
        accountId: 'acc-1',
        createdAt: at,
        updatedAt: at,
      ),
    );
    await DriftNoteRepository(db).save(
      Note(
        id: 'note-1',
        title: 'خطة الأسبوع',
        body: 'مراجعة الميزانية',
        createdAt: at,
        updatedAt: at,
      ),
    );
    await DriftTaskRepository(db).save(
      TaskItem(
        id: 'task-1',
        title: 'مراجعة الحسابات',
        status: TaskStatus.open,
        createdAt: at,
        updatedAt: at,
      ),
    );
    await DriftQrRepository(db).record('https://example.com', format: 'qr');
    await DriftAuditRepository(db).record('test.seed', 'صف تجريبي');
    // A PIN and a preference: the PIN is a credential and goes with the data,
    // the preference is not a record and stays.
    await settings.write(
      const AppSettings(languageCode: 'en', themeMode: ThemeMode.light)
          .copyWith(pinHash: 'hash', pinSalt: 'salt'),
    );
  }

  Future<int> rowsIn(String table) async {
    final result = await db.customSelect('SELECT COUNT(*) AS c FROM "$table"').getSingle();
    return result.read<int>('c');
  }

  test('deleteAllData empties every table it promises to empty', () async {
    await seed();

    // Everything the seed touched is really there before the delete.
    expect(await rowsIn(db.accounts.actualTableName), 1);
    expect(await rowsIn(db.txnEntries.actualTableName), 1);
    expect(await rowsIn(db.notes.actualTableName), 1);
    expect(await rowsIn(db.taskEntries.actualTableName), 1);
    expect(await rowsIn(db.qrScans.actualTableName), 1);
    expect(await rowsIn(db.auditEntries.actualTableName), greaterThan(0));

    await settings.deleteAllData();

    final settingsTable = db.settingsEntries.actualTableName;
    for (final table in db.allTables) {
      final name = table.actualTableName;
      if (name == settingsTable) continue;
      expect(await rowsIn(name), 0, reason: '$name still has rows');
    }

    // The lock is gone with the data it protected.
    final stored = await settings.read();
    expect(stored.pinHash, isNull);
    expect(stored.pinSalt, isNull);
    // Preferences are not records.
    expect(stored.languageCode, 'en');
    expect(stored.themeMode, ThemeMode.light);
  });
}
