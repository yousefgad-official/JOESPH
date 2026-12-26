import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_qr_repository.dart';
import 'package:joesph/domain/models/qr_scan.dart';

void main() {
  late AppDatabase db;
  late DriftQrRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftQrRepository(db);
  });

  tearDown(() => db.close());

  test('the same payload read twice stays one row', () async {
    final first = await repository.record('https://example.com/a');
    final second = await repository.record('https://example.com/a');

    expect(second.id, first.id);
    expect(await repository.watch().first, hasLength(1));
  });

  test('a code is classified so the history can label it', () {
    QrScan scan(String payload) =>
        QrScan(id: 'x', payload: payload, scannedAt: DateTime(2026, 12, 17));

    expect(scan('https://example.com').kind, QrKind.link);
    expect(scan('mailto:a@b.c').kind, QrKind.email);
    expect(scan('tel:+201000000000').kind, QrKind.phone);
    expect(scan('WIFI:S:home;T:WPA;P:secret;;').kind, QrKind.wifi);
    expect(scan('BEGIN:VCARD\nFN:Youssef').kind, QrKind.contact);
    expect(scan('مرحبا').kind, QrKind.text);
  });

  test('removing and clearing the history works', () async {
    final one = await repository.record('first');
    await repository.record('second');

    await repository.remove(one.id);
    expect((await repository.watch().first).single.payload, 'second');

    await repository.clear();
    expect(await repository.watch().first, isEmpty);
  });

  test('payloads are trimmed, so a stray space is not a new row', () async {
    await repository.record('  hello  ');
    await repository.record('hello');
    final rows = await repository.watch().first;
    expect(rows, hasLength(1));
    expect(rows.single.payload, 'hello');
  });
}
