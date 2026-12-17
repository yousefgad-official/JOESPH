import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/l10n/app_strings.dart';

void main() {
  test('Arabic and English define exactly the same keys', () {
    expect(
      AppStrings.arabic.keys.toSet(),
      equals(AppStrings.english.keys.toSet()),
    );
  });

  test('no string is empty in either language', () {
    for (final entry in AppStrings.arabic.entries) {
      expect(entry.value.trim(), isNotEmpty, reason: 'ar:${entry.key}');
    }
    for (final entry in AppStrings.english.entries) {
      expect(entry.value.trim(), isNotEmpty, reason: 'en:${entry.key}');
    }
  });
}
