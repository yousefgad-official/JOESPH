import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/features/worship/adhkar_library.dart';

/// The extra section is not the book: every item carries the report it comes
/// from, its number and its grade, because that grade is the whole difference
/// between these and the adhkar of «حصن المسلم».
void main() {
  final extra = AdhkarLibrary.parseExtra(
    File(AdhkarLibrary.extraAssetPath).readAsStringSync(),
  );
  final book = AdhkarLibrary.parse(
    File(AdhkarLibrary.assetPath).readAsStringSync(),
  );

  test('the extra adhkar are a section of their own, after the book', () {
    expect(extra, hasLength(1));
    expect(extra.single.items, hasLength(24));
    expect(
      book.any((chapter) => chapter.id == extra.single.id),
      isFalse,
      reason: 'the extra section must not take a chapter number of the book',
    );
  });

  test('every extra item names its source, its number and its grade', () {
    for (final item in extra.single.items) {
      expect(item.text.trim(), isNotEmpty, reason: item.id);
      expect(item.repeat, greaterThan(0), reason: item.id);
      expect(item.source.trim(), isNotEmpty, reason: item.id);
      expect(item.grade.trim(), isNotEmpty, reason: item.id);
    }
    final hadith = extra.single.items.where(
      (item) => item.grade == 'صحيح' || item.grade == 'حسن',
    );
    expect(hadith, hasLength(8), reason: 'eight reports outside the Quran');
    for (final item in hadith) {
      expect(
        item.grader.trim(),
        isNotEmpty,
        reason: '${item.id} says صحيح or حسن, so it has to say who said so',
      );
      expect(
        item.source,
        anyOf(contains('حديث'), contains('القرآن')),
        reason: '${item.id} has to point at the report itself',
      );
    }
  });

  test('no extra item repeats one of the book adhkar', () {
    String bare(String text) => text
        .replaceAll(RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
        .replaceAll('\u0640', '')
        .replaceAll(RegExp(r'[^\u0600-\u06FF ]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    final bookTexts = {
      for (final chapter in book)
        for (final item in chapter.items) bare(item.text),
    };
    for (final item in extra.single.items) {
      expect(
        bookTexts.contains(bare(item.text)),
        isFalse,
        reason: '${item.id} is already one of the book adhkar',
      );
    }
  });
}
