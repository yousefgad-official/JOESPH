// The Excel export has to produce a file that a spreadsheet program opens,
// not just bytes that look like a zip. This writes the real bytes to disk and
// reads them back as an OOXML package: every part a reader asks for is there,
// and the Arabic text survives the round trip.
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/export/xlsx.dart';

void main() {
  test('the workbook is a real OOXML package with the rows in it', () {
    final bytes = buildXlsx(
      sheetName: 'المعاملات',
      header: const ['التاريخ', 'النوع', 'المبلغ'],
      rows: const [
        ['2026-12-05', 'مصروف', 2000],
        ['2026-12-06', 'دخل', 8500.5],
      ],
    );

    final dir = Directory.systemTemp.createTempSync('joesph-xlsx-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/report.xlsx')..writeAsBytesSync(bytes);

    expect(file.lengthSync(), greaterThan(500));

    // A reader opens the package, not the file: these four parts are the
    // minimum every spreadsheet program needs.
    final archive = ZipDecoder().decodeBytes(file.readAsBytesSync());
    final names = archive.files.map((f) => f.name).toSet();
    for (final part in [
      '[Content_Types].xml',
      '_rels/.rels',
      'xl/workbook.xml',
      'xl/worksheets/sheet1.xml',
    ]) {
      expect(names, contains(part), reason: 'the package is missing $part');
    }

    final sheet = utf8.decode(
      archive.files
          .firstWhere((f) => f.name == 'xl/worksheets/sheet1.xml')
          .content,
    );
    expect(sheet, contains('التاريخ'));
    expect(sheet, contains('مصروف'));
    expect(sheet, contains('8500.5'));
    // An ampersand in a payee must not break the XML.
    expect(sheet, isNot(contains('& ')));
  });

  test('the bytes on disk are a file a reader can open', () {
    // A temporary folder exists in every environment - the build sandbox, CI
    // and a desktop - so this writes and reads a real file everywhere instead
    // of skipping where a particular path is missing.
    final dir = Directory.systemTemp.createTempSync('joesph_export_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/sample.xlsx';

    final bytes = buildXlsx(
      sheetName: 'المعاملات',
      header: const ['التاريخ', 'النوع', 'المبلغ'],
      rows: const [
        ['2026-12-05', 'مصروف', 2000],
      ],
    );
    File(path).writeAsBytesSync(bytes);

    final onDisk = File(path);
    expect(onDisk.existsSync(), isTrue);
    expect(onDisk.lengthSync(), bytes.length);
    expect(onDisk.readAsBytesSync(), bytes);

    // And what was written is still a readable package, not just bytes.
    final archive = ZipDecoder().decodeBytes(onDisk.readAsBytesSync());
    expect(
      archive.files.map((f) => f.name),
      contains('xl/worksheets/sheet1.xml'),
    );
  });

  test('a value with markup characters is escaped, not injected', () {
    final bytes = buildXlsx(
      sheetName: 'sheet',
      header: const ['payee'],
      rows: const [
        ['Ali & Sons <store>'],
      ],
    );
    final archive = ZipDecoder().decodeBytes(bytes);
    final sheet = utf8.decode(
      archive.files
          .firstWhere((f) => f.name == 'xl/worksheets/sheet1.xml')
          .content,
    );
    expect(sheet, contains('Ali &amp; Sons &lt;store&gt;'));
  });
}
