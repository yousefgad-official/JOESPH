import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../brand/brand.dart';

/// Puts scanned pages into one A4 PDF, one page per scan, each fitted to the
/// page without stretching it.
class ScanPdf {
  const ScanPdf._();

  static Future<Uint8List> build(
    List<Uint8List> pages, {
    String title = 'مستند ممسوح',
    DateTime? createdAt,
  }) async {
    final document = pw.Document(
      title: title,
      author: Brand.developerCredit,
      creator: Brand.name,
    );
    for (final page in pages) {
      final image = pw.MemoryImage(page);
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(12),
          build: (context) => pw.Center(
            child: pw.Image(image, fit: pw.BoxFit.contain),
          ),
        ),
      );
    }
    return document.save();
  }

  @visibleForTesting
  static int pageCount(Uint8List pdfBytes) {
    final text = String.fromCharCodes(pdfBytes);
    return RegExp(r'/Type\s*/Page[^s]').allMatches(text).length;
  }
}
