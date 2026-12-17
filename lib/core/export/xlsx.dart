import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Builds a minimal but valid .xlsx workbook: one sheet, inline strings for the
/// header row and plain cells below. Numbers are written as numbers so Excel
/// sums them; everything else is a string.
///
/// Kept dependency-light on purpose: the app has no server and no network, so
/// the file is assembled locally and handed to the system share sheet.
Uint8List buildXlsx({
  required String sheetName,
  required List<String> header,
  required List<List<Object?>> rows,
}) {
  String esc(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  String column(int index) {
    var i = index + 1;
    final letters = StringBuffer();
    while (i > 0) {
      final rem = (i - 1) % 26;
      letters.writeCharCode(65 + rem);
      i = (i - 1) ~/ 26;
    }
    return letters.toString();
  }

  String cell(int rowIndex, int colIndex, Object? value) {
    final ref = '${column(colIndex)}${rowIndex + 1}';
    if (value == null) return '';
    if (value is num) {
      return '<c r="$ref"><v>$value</v></c>';
    }
    final text = esc(value.toString());
    return '<c r="$ref" t="inlineStr"><is><t xml:space="preserve">$text</t></is></c>';
  }

  final sheet = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    ..write('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">')
    ..write('<sheetData>');
  sheet.write('<row r="1">');
  for (var c = 0; c < header.length; c++) {
    sheet.write(cell(0, c, header[c]));
  }
  sheet.write('</row>');
  for (var r = 0; r < rows.length; r++) {
    sheet.write('<row r="${r + 2}">');
    for (var c = 0; c < rows[r].length; c++) {
      sheet.write(cell(r + 1, c, rows[r][c]));
    }
    sheet.write('</row>');
  }
  sheet.write('</sheetData></worksheet>');

  final files = <String, String>{
    '[Content_Types].xml':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
        '</Types>',
    '_rels/.rels':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
        '</Relationships>',
    'xl/workbook.xml':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
        '<sheets><sheet name="${esc(sheetName)}" sheetId="1" r:id="rId1"/></sheets>'
        '</workbook>',
    'xl/_rels/workbook.xml.rels':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
        '</Relationships>',
    'xl/worksheets/sheet1.xml': sheet.toString(),
  };

  final archive = Archive();
  files.forEach((name, content) {
    final bytes = utf8.encode(content);
    archive.addFile(ArchiveFile(name, bytes.length, bytes));
  });
  return Uint8List.fromList(ZipEncoder().encode(archive));
}
