import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/backup/sheet_backup.dart';
import 'package:joesph/data/backup/sheet_codec.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/category.dart';
import 'package:joesph/domain/models/task_item.dart';
import 'package:joesph/domain/models/txn.dart';

Future<AppDatabase> _seeded() async {
  final db = AppDatabase(NativeDatabase.memory());
  final now = DateTime(2026, 12, 27, 3, 0);
  await db
      .into(db.accounts)
      .insert(
        AccountsCompanion.insert(
          id: 'acc-1',
          name: 'المحفظة',
          type: AccountType.cash,
          currency: 'EGP',
          createdAt: now,
          updatedAt: now,
        ),
      );
  await db
      .into(db.categories)
      .insert(
        CategoriesCompanion.insert(
          id: 'c1',
          name: 'طعام',
          kind: CategoryKind.expense,
          createdAt: now,
        ),
      );
  await db
      .into(db.notes)
      .insert(
        NotesCompanion.insert(
          id: 'n1',
          title: const Value('ملاحظة'),
          body: const Value('سطر أول، وسطر "تاني"'),
          createdAt: now,
          updatedAt: now,
        ),
      );
  await db
      .into(db.taskEntries)
      .insert(
        TaskEntriesCompanion.insert(
          id: 't1',
          title: 'اتصل بالبشمهندس',
          priority: TaskPriority.high,
          status: TaskStatus.open,
          createdAt: now,
          updatedAt: now,
        ),
      );
  await db
      .into(db.habits)
      .insert(
        HabitsCompanion.insert(
          id: 'h1',
          name: 'قراءة',
          schedule: '1111111',
          createdAt: now,
        ),
      );
  await db
      .into(db.tasbeehSessions)
      .insert(
        TasbeehSessionsCompanion.insert(
          id: 's1',
          target: 33,
          count: 33,
          finishedAt: now,
        ),
      );
  await db
      .into(db.txnEntries)
      .insert(
        TxnEntriesCompanion.insert(
          id: 'x1',
          type: TxnType.expense,
          amountMinor: 10000,
          currency: 'EGP',
          occurredAt: now,
          accountId: 'acc-1',
          categoryId: const Value('c1'),
          payee: const Value('سوبر ماركت'),
          createdAt: now,
          updatedAt: now,
        ),
      );
  return db;
}

void main() {
  test(
    'the workbook carries every kind of record back into a fresh install',
    () async {
      final source = await _seeded();
      final tables = await SheetBackup(source).exportTables();
      expect(
        tables.map((t) => t.name),
        SheetBackup.sheetOrder.map((k) => SheetBackup.sheetTitles[k]),
      );

      final file = SheetCodec.encodeXlsx(tables);
      final read = SheetCodec.decodeXlsx(file);

      final target = AppDatabase(NativeDatabase.memory());
      final backup = SheetBackup(target);
      final preview = await backup.inspect(read);
      expect(preview.errors, isEmpty);
      expect(preview.counts, {
        SheetBackup.notes: 1,
        SheetBackup.tasks: 1,
        SheetBackup.habits: 1,
        SheetBackup.tasbeeh: 1,
        SheetBackup.transactions: 1,
      });
      await backup.apply(read);

      final note = await target.select(target.notes).getSingle();
      expect(note.title, 'ملاحظة');
      expect(note.body, 'سطر أول، وسطر "تاني"');
      final task = await target.select(target.taskEntries).getSingle();
      expect(task.priority, TaskPriority.high);
      final txn = await target.select(target.txnEntries).getSingle();
      expect(txn.amountMinor, 10000);
      // The install had no account, so the row's account came with the file.
      final account = await target.select(target.accounts).getSingle();
      expect(account.name, 'المحفظة');
      expect(txn.accountId, account.id);
      expect(txn.categoryId, equals(null));
      expect(txn.payee, 'سوبر ماركت');
      expect((await target.select(target.habits).getSingle()).name, 'قراءة');
      expect(
        (await target.select(target.tasbeehSessions).getSingle()).count,
        33,
      );

      await source.close();
      await target.close();
    },
  );

  test('a row the file gets wrong is refused with its line number', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final preview = await SheetBackup(db).inspect([
      const SheetTable(
        name: 'المهام',
        rows: [
          ['العنوان', 'الأولوية'],
          ['مهمة سليمة', 'high'],
          ['', 'low'],
        ],
      ),
    ]);
    expect(preview.counts[SheetBackup.tasks], 1);
    expect(preview.errors.single.row, 3);
    expect(preview.errors.single.message, 'العنوان فاضي');
    await db.close();
  });

  test('a csv of notes reads back as notes', () async {
    final db = AppDatabase(NativeDatabase.memory());
    const csv = 'العنوان,النص\nملاحظة,نص\n';
    final preview = await SheetBackup(db)
        .inspect([SheetTable(name: 'notes', rows: SheetCodec.decodeCsv(csv))]);
    expect(preview.counts[SheetBackup.notes], 1);
    expect(preview.errors, isEmpty);
    await db.close();
  });
}
