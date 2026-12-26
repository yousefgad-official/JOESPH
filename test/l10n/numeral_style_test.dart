import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/brand/brand.dart';
import 'package:joesph/core/l10n/app_strings.dart';

/// One rule, in two halves: a string literal never carries an Arabic-Indic
/// digit (this test), and a number drawn on an Arabic screen is converted where
/// it is drawn, through Numerals (core/format/numerals.dart). Latin digits in
/// the source are what makes the second half possible.
void main() {
  test('no Arabic string carries Arabic-Indic digits', () {
    final arabicDigits = RegExp('[\u0660-\u0669]');
    final offenders = <String>[];
    for (final entry in AppStrings.arabic.entries) {
      if (arabicDigits.hasMatch(entry.value)) {
        offenders.add('${entry.key}: ${entry.value}');
      }
    }
    expect(offenders, isEmpty, reason: offenders.join(', '));
  });

  test('the brand tagline spells خطّط with a ط', () {
    expect(Brand.taglineAr.codeUnits, [
      0x631,
      0x62a,
      0x651,
      0x628,
      0x20,
      0x2022,
      0x20,
      0x62e,
      0x637,
      0x651,
      0x637,
      0x20,
      0x2022,
      0x20,
      0x62d,
      0x642,
      0x651,
      0x642,
    ]);
  });
}
