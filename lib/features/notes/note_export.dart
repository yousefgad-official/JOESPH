import 'dart:convert';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/pdf/branded_pdf.dart';
import '../../domain/models/note.dart';

/// The same note as a file the user can keep or send: plain text, Markdown, or
/// a PDF laid out in the app's own Arabic face.
///
/// The formatting is read from the note's rich body, so a heading stays a
/// heading and a checklist stays a checklist in the Markdown. A note written
/// before the editor was rich exports its words as they are.
class NoteExport {
  const NoteExport._();

  static String toText(Note note) {
    final title = note.title.trim();
    final body = note.body.trim();
    if (title.isEmpty) return body;
    if (body.isEmpty) return title;
    return '$title\n\n$body';
  }

  static String toMarkdown(Note note) {
    final out = StringBuffer();
    final title = note.title.trim();
    if (title.isNotEmpty) out.writeln('# $title\n');

    final delta = note.bodyDelta;
    final ops = _ops(delta);
    if (ops == null) {
      out.write(note.body);
      return out.toString();
    }

    final line = StringBuffer();
    Map<String, dynamic> lineAttributes = const {};
    var inCode = false;

    void flush() {
      final text = line.toString();
      line.clear();
      final attributes = lineAttributes;
      lineAttributes = const {};
      final header = attributes['header'];
      if (header is int && header >= 1 && header <= 3) {
        out.writeln('${'#' * (header + 1)} $text');
        return;
      }
      if (attributes['blockquote'] == true) {
        out.writeln('> $text');
        return;
      }
      if (attributes['code-block'] == true) {
        if (!inCode) {
          out.writeln('```');
          inCode = true;
        }
        out.writeln(text);
        return;
      }
      if (inCode) {
        out.writeln('```');
        inCode = false;
      }
      switch (attributes['list']) {
        case 'bullet':
          out.writeln('- $text');
        case 'ordered':
          out.writeln('1. $text');
        case 'checked':
          out.writeln('- [x] $text');
        case 'unchecked':
          out.writeln('- [ ] $text');
        default:
          out.writeln(text);
      }
    }

    for (final op in ops) {
      final insert = op['insert'];
      if (insert is! String) continue;
      final attributes = (op['attributes'] as Map?)?.cast<String, dynamic>();
      final parts = insert.split('\n');
      for (var i = 0; i < parts.length; i++) {
        if (parts[i].isNotEmpty) line.write(_inline(parts[i], attributes));
        if (i < parts.length - 1) {
          // The block style sits on the newline that ends the line, the way
          // Quill writes it.
          lineAttributes = attributes ?? const {};
          flush();
        }
      }
    }
    if (line.isNotEmpty) flush();
    if (inCode) out.writeln('```');
    return out.toString();
  }

  static Future<Uint8List> toPdf(Note note, {bool rtl = true}) async {
    final font = await BrandedPdf.loadFont();
    final document = pw.Document(
      title: note.title.trim().isEmpty ? null : note.title.trim(),
    );
    final direction = rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr;
    final paragraphs = note.body
        .split(RegExp(r'\n'))
        .map((line) => line.trim())
        .toList();

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        footer: (context) => BrandedPdf.footer(context, font: font),
        build: (context) => [
          if (note.title.trim().isNotEmpty)
            pw.Text(
              note.title.trim(),
              textDirection: direction,
              style: pw.TextStyle(
                font: font,
                // The title sits on the same scale as the app's headings: 22 is
                // a size no screen uses, and the export is a screen on paper.
                fontSize: 24,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          pw.SizedBox(height: 12),
          for (final line in paragraphs)
            if (line.isEmpty)
              pw.SizedBox(height: 8)
            else
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Text(
                  line,
                  textDirection: direction,
                  style: pw.TextStyle(font: font, fontSize: 12, lineSpacing: 4),
                ),
              ),
        ],
      ),
    );
    return document.save();
  }

  static String _inline(String text, Map<String, dynamic>? attributes) {
    if (attributes == null || attributes.isEmpty) return text;
    var out = text;
    if (attributes['code'] == true) out = '`$out`';
    if (attributes['bold'] == true) out = '**$out**';
    if (attributes['italic'] == true) out = '*$out*';
    if (attributes['underline'] == true) out = '<u>$out</u>';
    if (attributes['strike'] == true) out = '~~$out~~';
    final link = attributes['link'];
    if (link is String && link.isNotEmpty) out = '[$out]($link)';
    return out;
  }

  static List<Map<String, dynamic>>? _ops(String? delta) {
    if (delta == null || delta.isEmpty) return null;
    try {
      final decoded = jsonDecode(delta);
      if (decoded is! List) return null;
      return decoded
          .whereType<Map>()
          .map((op) => op.cast<String, dynamic>())
          .toList();
    } catch (_) {
      return null;
    }
  }
}
