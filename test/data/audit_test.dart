import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_audit_repository.dart';

void main() {
  late AppDatabase db;
  late DriftAuditRepository audit;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    audit = DriftAuditRepository(db);
  });

  tearDown(() async => db.close());

  test('changes are recorded newest first', () async {
    await audit.record('txn.save', 'معاملة اتسجلت');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await audit.record('backup.create', 'نسخة احتياطية اتعملت');

    final entries = await audit.watchRecent().first;
    expect(entries.length, 2);
    expect(entries.first.kind, 'backup.create');
    expect(entries.last.kind, 'txn.save');
  });

  test('the log can be cleared', () async {
    await audit.record('lock.set', 'قفل التفعيل');
    await audit.clear();
    expect(await audit.watchRecent().first, isEmpty);
  });

  test('a long detail is trimmed to the column limit', () async {
    await audit.record('test', 'x' * 500);
    final entry = (await audit.watchRecent().first).single;
    expect(entry.detail.length, lessThanOrEqualTo(200));
  });
}
