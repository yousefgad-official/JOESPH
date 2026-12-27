import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// One table of rows, the way a sheet or a CSV holds them.
///
/// The first row is the header. Everything is text in the file: a number the
/// user typed and a number the app wrote read back the same, and the importer
/// decides what each column means.
class SheetTable {
  const SheetTable({required this.name, required this.rows});

  final String name;
  final List<List<String>> rows;

  int get rowCount => rows.isEmpty ? 0 : rows.length - 1;

  Map<String, int> get headerIndex => {
    for (var i = 0; i < (rows.isEmpty ? 0 : rows.first.length); i++)
      rows.first[i].trim(): i,
  };
}

/// Reads and writes the workbook the backup screen exports.
///
/// Written by hand on top of the archive package: an .xlsx is a zip of a few
/// XML parts, and the app needs one sheet per kind of record, text cells and
/// nothing else. No formula, no style, no shared string table on the way out;
/// on the way in it accepts what Excel writes back, which means shared strings
/// and numbers as well.
class SheetCodec {
  const SheetCodec._();

  static const _contentTypes =
      'application/vnd.openxmlformats-officedocument.'
      'spreadsheetml.sheet.main+xml';

  /// The workbook, one sheet per table, in the order given.
  static Uint8List encodeXlsx(List<SheetTable> tables) {
    final files = <String, String>{};
    final sheetEntries = StringBuffer();
    final relEntries = StringBuffer();
    final overrides = StringBuffer();

    for (var i = 0; i < tables.length; i++) {
      final number = i + 1;
      sheetEntries.writeln(
        '<sheet name="${_escape(_sheetName(tables[i].name))}" '
        'sheetId="$number" r:id="rId$number"/>',
      );
      relEntries.writeln(
        '<Relationship Id="rId$number" Type="http://schemas.openxmlformats.org/'
        'officeDocument/2006/relationships/worksheet" '
        'Target="worksheets/sheet$number.xml"/>',
      );
      overrides.writeln(
        '<Override PartName="/xl/worksheets/sheet$number.xml" '
        'ContentType="application/vnd.openxmlformats-officedocument.'
        'spreadsheetml.worksheet+xml"/>',
      );
      files['xl/worksheets/sheet$number.xml'] = _sheetXml(tables[i]);
    }

    files['[Content_Types].xml'] =
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/'
        'content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-'
        'package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="$_contentTypes"/>'
        '$overrides'
        '</Types>';
    files['_rels/.rels'] =
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/'
        'relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/'
        'officeDocument/2006/relationships/officeDocument" '
        'Target="xl/workbook.xml"/>'
        '</Relationships>';
    files['xl/workbook.xml'] =
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/'
        'main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/'
        'relationships">'
        '<sheets>$sheetEntries</sheets>'
        '</workbook>';
    files['xl/_rels/workbook.xml.rels'] =
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/'
        'relationships">$relEntries</Relationships>';

    final archive = Archive();
    for (final entry in files.entries) {
      final bytes = utf8.encode(entry.value);
      archive.addFile(ArchiveFile(entry.key, bytes.length, bytes));
    }
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  /// The tables an .xlsx holds, in workbook order.
  static List<SheetTable> decodeXlsx(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    String? read(String name) {
      for (final file in archive.files) {
        if (file.name.toLowerCase() == name.toLowerCase()) {
          final content = file.content;
          if (content is List<int>) return utf8.decode(content);
          return content.toString();
        }
      }
      return null;
    }

    final workbook = read('xl/workbook.xml');
    if (workbook == null) throw const FormatException('no workbook');
    final rels = read('xl/_rels/workbook.xml.rels') ?? '';
    final targets = <String, String>{
      for (final match in RegExp(
        r'<Relationship\b[^>]*Id="([^"]+)"[^>]*Target="([^"]+)"',
      ).allMatches(rels))
        match.group(1)!: match.group(2)!,
    };
    final shared = _sharedStrings(read('xl/sharedStrings.xml'));

    final tables = <SheetTable>[];
    for (final match in RegExp(
      r'<sheet\b[^>]*name="([^"]*)"[^>]*r:id="([^"]+)"',
    ).allMatches(workbook)) {
      final name = _unescape(match.group(1)!);
      final target = targets[match.group(2)!];
      if (target == null) continue;
      final path = target.startsWith('/')
          ? target.substring(1)
          : 'xl/${target.replaceFirst(RegExp('^\./'), '')}';
      final xml = read(path);
      if (xml == null) continue;
      tables.add(SheetTable(name: name, rows: _rows(xml, shared)));
    }
    return tables;
  }

  /// A CSV the spreadsheet programs open without a prompt: UTF-8, with the
  /// byte-order mark that tells Excel which encoding it is reading.
  static Uint8List encodeCsv(SheetTable table) {
    final out = StringBuffer('\uFEFF');
    for (final row in table.rows) {
      out.writeln(row.map(_csvCell).join(','));
    }
    return Uint8List.fromList(utf8.encode(out.toString()));
  }

  /// The rows of a CSV, quoted cells and all.
  static List<List<String>> decodeCsv(String text) {
    final body = text.startsWith('\uFEFF') ? text.substring(1) : text;
    final rows = <List<String>>[];
    var row = <String>[];
    final cell = StringBuffer();
    var quoted = false;
    for (var i = 0; i < body.length; i++) {
      final char = body[i];
      if (quoted) {
        if (char == '"') {
          if (i + 1 < body.length && body[i + 1] == '"') {
            cell.write('"');
            i++;
          } else {
            quoted = false;
          }
        } else {
          cell.write(char);
        }
        continue;
      }
      switch (char) {
        case '"':
          quoted = true;
        case ',':
          row.add(cell.toString());
          cell.clear();
        case '\r':
          break;
        case '\n':
          row.add(cell.toString());
          cell.clear();
          rows.add(row);
          row = <String>[];
        default:
          cell.write(char);
      }
    }
    if (cell.isNotEmpty || row.isNotEmpty) {
      row.add(cell.toString());
      rows.add(row);
    }
    return rows;
  }

  static String _sheetXml(SheetTable table) {
    final rows = StringBuffer();
    for (var r = 0; r < table.rows.length; r++) {
      rows.write('<row r="${r + 1}">');
      final row = table.rows[r];
      for (var c = 0; c < row.length; c++) {
        final value = row[c];
        if (value.isEmpty) continue;
        final ref = '${_columnName(c)}${r + 1}';
        rows.write(
          '<c r="$ref" t="inlineStr"><is><t xml:space="preserve">'
          '${_escape(value)}</t></is></c>',
        );
      }
      rows.write('</row>');
    }
    return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/'
        'main"><sheetData>$rows</sheetData></worksheet>';
  }

  static List<List<String>> _rows(String xml, List<String> shared) {
    final rows = <List<String>>[];
    for (final rowMatch in RegExp(
      r'<row\b[^>]*>(.*?)</row>',
      dotAll: true,
    ).allMatches(xml)) {
      final row = <String>[];
      for (final cellMatch in RegExp(
        r'<c\b([^>]*)(?:/>|>(.*?)</c>)',
        dotAll: true,
      ).allMatches(rowMatch.group(1)!)) {
        final attrs = cellMatch.group(1) ?? '';
        final body = cellMatch.group(2) ?? '';
        final column = RegExp(r'r="([A-Z]+)\d+"').firstMatch(attrs);
        final index = column == null
            ? row.length
            : _columnIndex(column.group(1)!);
        while (row.length < index) {
          row.add('');
        }
        row.add(_cellValue(attrs, body, shared));
      }
      rows.add(row);
    }
    return rows;
  }

  static String _cellValue(String attrs, String body, List<String> shared) {
    final type = RegExp(r't="([^"]+)"').firstMatch(attrs)?.group(1);
    if (type == 'inlineStr') {
      final parts = RegExp(
        r'<t\b[^>]*>(.*?)</t>',
        dotAll: true,
      ).allMatches(body).map((m) => _unescape(m.group(1)!));
      return parts.join();
    }
    final raw = RegExp(
      r'<v>(.*?)</v>',
      dotAll: true,
    ).firstMatch(body)?.group(1);
    if (raw == null) return '';
    if (type == 's') {
      final at = int.tryParse(raw);
      if (at != null && at >= 0 && at < shared.length) return shared[at];
      return '';
    }
    return _unescape(raw);
  }

  static List<String> _sharedStrings(String? xml) {
    if (xml == null) return const [];
    return [
      for (final item in RegExp(
        r'<si>(.*?)</si>',
        dotAll: true,
      ).allMatches(xml))
        RegExp(
          r'<t\b[^>]*>(.*?)</t>',
          dotAll: true,
        ).allMatches(item.group(1)!).map((m) => _unescape(m.group(1)!)).join(),
    ];
  }

  /// Excel refuses a sheet name longer than 31 characters or carrying any of
  /// these marks, so the name is cut down to what it accepts.
  static String _sheetName(String name) {
    final cleaned = name.replaceAll(RegExp(r'[\[\]:*?/\\]'), ' ').trim();
    final cut = cleaned.length > 31 ? cleaned.substring(0, 31) : cleaned;
    return cut.isEmpty ? 'Sheet' : cut;
  }

  static String _columnName(int index) {
    var value = index;
    final name = StringBuffer();
    do {
      name.write(String.fromCharCode(65 + value % 26));
      value = value ~/ 26 - 1;
    } while (value >= 0);
    return name.toString().split('').reversed.join();
  }

  static int _columnIndex(String letters) {
    var index = 0;
    for (final char in letters.split('')) {
      index = index * 26 + (char.codeUnitAt(0) - 64);
    }
    return index - 1;
  }

  static String _csvCell(String value) {
    if (!value.contains(RegExp('[",\n\r]'))) return value;
    return '"${value.replaceAll('"', '""')}"';
  }

  static String _escape(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  static String _unescape(String value) => value
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&amp;', '&');
}
