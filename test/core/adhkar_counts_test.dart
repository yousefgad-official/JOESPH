import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/domain/models/adhkar.dart';
import 'package:joesph/features/worship/adhkar_library.dart';

/// The repeat count of every dhikr comes from the book's own words, not from
/// the item's position in the list.
///
/// The shipped file used to carry the sequence number in `repeat`: the first
/// dhikr said "x1", the second "x2", and by the end of the morning chapter a
/// dhikr said once asked to be repeated twenty-four times. The client saw the
/// numbers were wrong before anyone opened the file.
void main() {
  final String raw = File('assets/adhkar/hisn_almuslim.json').readAsStringSync();
  final List<AdhkarChapter> chapters = AdhkarLibrary.parse(raw);

  test('no chapter carries 1, 2, 3 ... as its counts', () {
    final List<String> offenders = <String>[];
    for (final AdhkarChapter chapter in chapters) {
      final List<int> repeats = chapter.items.map((Dhikr d) => d.repeat).toList();
      if (repeats.length < 3) {
        continue;
      }
      final List<int> sequence = <int>[
        for (int i = 1; i <= repeats.length; i++) i,
      ];
      if (sequence.toString() == repeats.toString()) {
        offenders.add('${chapter.id} ${chapter.title}');
      }
    }
    expect(
      offenders,
      isEmpty,
      reason: 'these chapters count positions, not repetitions:\n${offenders.join('\n')}',
    );
  });

  test('every count is at least one', () {
    for (final AdhkarChapter chapter in chapters) {
      for (final Dhikr item in chapter.items) {
        expect(item.repeat, greaterThanOrEqualTo(1), reason: '${chapter.id} / ${item.id}');
      }
    }
  });

  test('the counts the book states are the ones that ship', () {
    final AdhkarChapter morning = chapters.firstWhere((AdhkarChapter c) => c.id == 27);
    int repeatWhere(String needle) => morning.items
        .firstWhere((Dhikr d) => d.text.contains(needle))
        .repeat;

    // Each of these states its own number in the text.
    expect(repeatWhere('قُلْ هُوَ اللَّهُ أَحَدٌ'), 3, reason: 'the three Quls');
    // The book gives this one once. The file said seven, which comes from a
    // separate report the book does not carry here, and the counter made the
    // reader say it seven times.
    expect(repeatWhere('حَسْبِيَ اللَّهُ'), 1);
    expect(repeatWhere('رَضِيتُ بِاللَّهِ'), 3);
    expect(repeatWhere('أَسْتَغْفِرُ اللَّهَ'), 100);
  });

  test('every dhikr carries its text', () {
    for (final AdhkarChapter chapter in chapters) {
      for (final Dhikr item in chapter.items) {
        expect(item.text.trim(), isNotEmpty, reason: item.id);
      }
    }
  });
}
