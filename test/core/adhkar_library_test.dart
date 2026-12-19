import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/features/worship/adhkar_library.dart';

/// The collection is the book, so the tests check the book's shape: every
/// chapter present, every item with its text, its repeat count and where it is
/// reported from. A paraphrase or a hand-typed item would fail these.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every chapter of the book ships with its adhkar', () async {
    final loaded = await AdhkarLibrary.load(rootBundle);
    // The book, then the separate section of extra adhkar after it.
    final chapters = loaded.where((chapter) => chapter.id <= 132).toList();
    expect(loaded.length, 133, reason: '132 chapters and the extra section');
    expect(chapters.length, 132, reason: 'the book has 132 chapters');
    expect(
      chapters.expand((chapter) => chapter.items).length,
      267,
      reason: 'the book carries 267 adhkar',
    );
    for (final chapter in chapters) {
      expect(chapter.title.trim(), isNotEmpty);
      expect(
        chapter.items,
        isNotEmpty,
        reason: 'chapter ${chapter.id} shipped without an item',
      );
      for (final item in chapter.items) {
        expect(item.text.trim(), isNotEmpty, reason: item.id);
        expect(item.repeat, greaterThan(0), reason: item.id);
        expect(item.source.trim(), isNotEmpty, reason: item.id);
      }
    }
  });

  test('the chapters read every day come first', () async {
    final chapters = (await AdhkarLibrary.load(rootBundle))
        .where((chapter) => chapter.id <= 132)
        .toList();
    expect(
      chapters.take(AdhkarLibrary.dailyChapterIds.length).map((c) => c.id),
      AdhkarLibrary.dailyChapterIds,
    );
  });

  test('the text is the book text, with the opening the app used to drop',
      () async {
    final chapters = (await AdhkarLibrary.load(rootBundle))
        .where((chapter) => chapter.id <= 132)
        .toList();
    final morning = chapters.firstWhere((chapter) => chapter.id == 27);
    expect(morning.title, 'أذكار الصباح والمساء');
    // Compared without the diacritics: the order of a shadda and a fatha is
    // part of the byte string, not part of the words.
    final opening = _bare(morning.items.first.text);
    expect(
      opening,
      startsWith(_bare('أعوذ بالله من الشيطان الرجيم')),
      reason: 'the isti\'adha before Ayat al-Kursi was missing before',
    );
  });

  test('every id is unique, so a counter belongs to one dhikr', () async {
    final chapters = await AdhkarLibrary.load(rootBundle);
    final ids = [for (final c in chapters) for (final i in c.items) i.id];
    expect(ids.toSet().length, ids.length);
  });
}

/// The words without their diacritics, for comparing a text with a quotation.
String _bare(String text) =>
    text.replaceAll(RegExp('[\u064B-\u065F\u0670\u0640]'), '').trim();
