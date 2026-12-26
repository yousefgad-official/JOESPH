import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_transaction_repository.dart';
import 'package:joesph/domain/models/txn.dart';
import 'package:joesph/domain/models/txn_attachment.dart';

/// Files hung on a movement: a receipt, an invoice.
void main() {
  late AppDatabase db;
  late DriftTransactionRepository repository;

  final now = DateTime(2026, 12, 27, 1);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftTransactionRepository(db);
    await db.customStatement(
      "INSERT INTO accounts (id, name, type, opening_balance_minor, currency, archived, created_at, updated_at) "
      "VALUES ('acc', 'cash', 'cash', 0, 'EGP', 0, ${now.millisecondsSinceEpoch}, ${now.millisecondsSinceEpoch})",
    );
    for (final id in ['x1', 'x2']) {
      await repository.save(
        Txn(
          id: id,
          type: TxnType.expense,
          amountMinor: 1000,
          currency: 'EGP',
          occurredAt: now,
          accountId: 'acc',
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  });

  tearDown(() => db.close());

  TxnAttachment file(String id, String txnId) => TxnAttachment(
    id: id,
    txnId: txnId,
    path: '/files/$id.jpg',
    name: '$id.jpg',
    addedAt: now,
  );

  test('a file added to a movement comes back on that movement only', () async {
    await repository.addAttachment(file('f1', 'x1'));
    expect((await repository.watchAttachments('x1').first).single.id, 'f1');
    expect(await repository.watchAttachments('x2').first, isEmpty);
  });

  test('removing a file leaves the movement and its other files', () async {
    await repository.addAttachment(file('f1', 'x1'));
    await repository.addAttachment(file('f2', 'x1'));
    await repository.removeAttachment('f1');
    expect((await repository.watchAttachments('x1').first).map((f) => f.id), [
      'f2',
    ]);
  });

  test('deleting a movement takes its files with it', () async {
    await repository.addAttachment(file('f1', 'x1'));
    await repository.delete('x1');
    expect(await repository.watchAttachments('x1').first, isEmpty);
  });
}
