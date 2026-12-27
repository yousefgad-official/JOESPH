import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/backup/sheet_codec.dart';

void main() {
  const notes = SheetTable(
    name: 'notes',
    rows: [
      ['title', 'body', 'updated'],
      ['ملاحظة', 'سطر أول، وسطر "تاني"', '2026-12-27 03:00'],
      ['a < b & c > d', '', '12'],
    ],
  );
  const tasks = SheetTable(
    name: 'tasks',
    rows: [
      ['title', 'done'],
      ['اتصل بالبشمهندس', 'false'],
    ],
  );

  test('a workbook keeps its sheets, its Arabic and its marks', () {
    final bytes = SheetCodec.encodeXlsx([notes, tasks]);
    final read = SheetCodec.decodeXlsx(bytes);
    expect(read.map((t) => t.name), ['notes', 'tasks']);
    expect(read.first.rows, notes.rows);
    expect(read.last.rows, tasks.rows);
  });

  test('a csv reads back what it wrote, quotes and all', () {
    final bytes = SheetCodec.encodeCsv(notes);
    expect(bytes.sublist(0, 3), [0xEF, 0xBB, 0xBF]);
    final rows = SheetCodec.decodeCsv(utf8.decode(bytes));
    expect(rows, notes.rows);
  });

  test('a sheet name longer than Excel allows is cut', () {
    final bytes = SheetCodec.encodeXlsx([
      SheetTable(
        name: 'x' * 40,
        rows: [
          ['a'],
        ],
      ),
    ]);
    expect(SheetCodec.decodeXlsx(bytes).single.name.length, 31);
  });
}
