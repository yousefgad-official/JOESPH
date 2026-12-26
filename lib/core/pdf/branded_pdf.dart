import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../brand/brand.dart';

/// Builds a JOESPH PDF: the footer carries the app name, the tagline and the
/// credit line, all taken from the one brand constant so they cannot drift.
class BrandedPdf {
  const BrandedPdf._();

  /// The Arabic face the app ships, so Arabic in a generated PDF is real
  /// Arabic. Without it the built-in PDF fonts have no Arabic glyphs at all.
  ///
  /// This pointed at `Cairo.ttf`, a single file that the identity work replaced
  /// with weighted faces; the load then failed into the catch below and every
  /// exported PDF came out with no Arabic in it. One constant, used by the
  /// loader and by the test, so the name cannot drift again.
  static const String fontAsset =
      'assets/fonts/IBMPlexSansArabic-Regular.ttf';

  static Future<pw.Font?> loadFont() async {
    try {
      final data = await rootBundle.load(fontAsset);
      return pw.Font.ttf(data);
    } catch (_) {
      return null;
    }
  }

  static pw.Widget footer(pw.Context context, {pw.Font? font}) => pw.Column(
    mainAxisSize: pw.MainAxisSize.min,
    crossAxisAlignment: pw.CrossAxisAlignment.center,
    children: [
      pw.Divider(color: PdfColors.grey400, thickness: 0.6),
      pw.SizedBox(height: 4),
      pw.Text(
        Brand.name,
        style: pw.TextStyle(
          font: font,
          fontSize: 10,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
      pw.Text(
        Brand.descriptor,
        style: pw.TextStyle(font: font, fontSize: 7, color: PdfColors.grey700),
      ),
      pw.Text(
        Brand.developerCreditAr,
        textDirection: pw.TextDirection.rtl,
        style: pw.TextStyle(font: font, fontSize: 7, color: PdfColors.grey700),
      ),
      pw.SizedBox(height: 2),
      pw.Text(
        '${context.pageNumber} / ${context.pagesCount}',
        style: pw.TextStyle(font: font, fontSize: 7, color: PdfColors.grey600),
      ),
    ],
  );

  /// A titled document with [lines] of body text, branded at the foot of every
  /// page.
  static Future<Uint8List> build({
    required String title,
    required List<String> lines,
    DateTime? generatedAt,
    pw.Font? font,
  }) async {
    final typeface = font ?? await loadFont();
    final document = pw.Document(
      title: title,
      author: Brand.developerCredit,
      creator: Brand.name,
    );
    final when = generatedAt ?? DateTime.now();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 32, 28, 24),
        footer: (context) => footer(context, font: typeface),
        build: (context) => [
          pw.Text(
            title,
            textDirection: pw.TextDirection.rtl,
            style: pw.TextStyle(
              font: typeface,
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            _formatDate(when),
            style: pw.TextStyle(
              font: typeface,
              fontSize: 9,
              color: PdfColors.grey700,
            ),
          ),
          pw.SizedBox(height: 14),
          for (final line in lines)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 6),
              child: pw.Text(
                line,
                textDirection: pw.TextDirection.rtl,
                style: pw.TextStyle(
                  font: typeface,
                  fontSize: 11,
                  lineSpacing: 3,
                ),
              ),
            ),
        ],
      ),
    );
    return document.save();
  }

  static String _formatDate(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
