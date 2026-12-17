import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/pdf/branded_pdf.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_document_repository.dart';
import 'package:joesph/domain/models/document_item.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  late AppDatabase db;
  late DriftDocumentRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftDocumentRepository(db);
  });

  tearDown(() => db.close());

  test('the kind is read from the file extension', () {
    expect(DocumentItem.kindFromPath('/a/b/report.PDF'), DocumentKind.pdf);
    expect(DocumentItem.kindFromPath('/a/letter.docx'), DocumentKind.word);
    expect(DocumentItem.kindFromPath('/a/notes.md'), DocumentKind.text);
    expect(DocumentItem.kindFromPath('/a/scan.jpeg'), DocumentKind.image);
    expect(DocumentItem.kindFromPath('/a/archive.zip'), DocumentKind.other);
  });

  test('adding the same document twice keeps one row', () async {
    final first = await repository.add(
      path: '/docs/lease.pdf',
      title: 'lease.pdf',
    );
    final second = await repository.add(
      path: '/docs/lease.pdf',
      title: 'lease.pdf',
    );
    expect(second.id, first.id);
    expect(await repository.watch().first, hasLength(1));
    expect(first.kind, DocumentKind.pdf);
  });

  test('search matches the title and favourites filter to starred rows',
      () async {
    final lease = await repository.add(
      path: '/docs/lease.pdf',
      title: 'عقد الإيجار.pdf',
    );
    await repository.add(path: '/docs/tax.pdf', title: 'الإقرار الضريبي.pdf');
    await repository.toggleFavourite(lease.id);

    expect(await repository.watch(query: 'الإيجار').first, hasLength(1));
    expect(
      (await repository.watch(favouritesOnly: true).first).single.id,
      lease.id,
    );
  });

  test('a branded PDF is a real PDF file with Arabic in it', () async {
    // The font comes from the asset the app ships, which is what makes the
    // Arabic readable instead of empty boxes.
    final fontBytes = File('assets/fonts/Cairo.ttf').readAsBytesSync();
    final font = pw.Font.ttf(ByteData.view(fontBytes.buffer));

    final bytes = await BrandedPdf.build(
      title: 'الملخص الشهري',
      lines: const ['دخل الشهر: 4,750.00 ج.م', 'مصروف الشهر: 250.00 ج.م'],
      font: font,
    );

    expect(bytes.length, greaterThan(1000));
    // Every PDF starts with this signature; a failed build would not produce it.
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });

  test('renaming labels the entry and leaves the path alone', () async {
    final item = await repository.add(
      path: '/docs/lease.pdf',
      title: 'lease.pdf',
    );
    await repository.rename(item.id, '  عقد الشقة  ');
    var rows = await repository.watch().first;
    var renamed = rows.firstWhere((row) => row.id == item.id);
    expect(renamed.title, 'عقد الشقة');
    expect(renamed.path, '/docs/lease.pdf');

    // An empty name is not a name: the old one stays.
    await repository.rename(item.id, '   ');
    rows = await repository.watch().first;
    renamed = rows.firstWhere((row) => row.id == item.id);
    expect(renamed.title, 'عقد الشقة');
  });
}
