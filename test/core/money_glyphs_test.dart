import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/format/money.dart';
import 'package:joesph/core/format/numerals.dart';

/// Every character the app draws has to exist in the font that draws it.
///
/// The Arabic thousands separator U+066C is not in Tajawal, so a string that
/// carries it draws a hollow box where the digit grouping should be. The app
/// itself formats money with a Latin comma, which the fonts do have; this test
/// keeps the missing glyph out of the source in the first place, and checks the
/// formatter never starts producing it.
void main() {
  test('no source string carries a separator the font cannot draw', () {
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final text = entity.readAsStringSync();
      if (text.contains('\u066C') || text.contains('\u066B')) {
        offenders.add(entity.path);
      }
    }
    expect(
      offenders,
      isEmpty,
      reason: 'U+066C is not in Tajawal and draws as a box: $offenders',
    );
  });

  test('an Arabic amount is digits the font draws', () {
    for (final minor in [985000, 5050, 145000, 1234, 100000000]) {
      final shown = Numerals.of(
        Money(minor, 'EGP').format(languageCode: 'ar'),
        isArabic: true,
      );
      expect(shown, isNot(contains('\u066C')));
      expect(shown, isNot(contains('\u066B')));
    }
  });
}
