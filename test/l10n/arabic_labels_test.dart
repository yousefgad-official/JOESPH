import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/l10n/keys.dart';

/// Format names and brand words that are deliberately Latin in the Arabic UI.
const Set<String> _allowedLatin = {
  'PDF',
  'CSV',
  'XLSX',
  'QR',
  'JOESPH',
  'EGP',
  'Wi-Fi',
  'OCR',
  'SRT',
  'VTT',
  // A language names itself in its own script.
  'English',
};

void main() {
  test('the transaction type labels are Arabic words', () {
    for (final key in [L.income, L.expense, L.transfer]) {
      final value = AppStrings.arabic[key]!;
      expect(
        RegExp(r'[\u0600-\u06FF]').hasMatch(value),
        isTrue,
        reason: 'ar:$key is "$value", which is not Arabic',
      );
    }
  });

  test('no Arabic string is a bare Latin identifier', () {
    // A code identifier such as "expense" or "TreasuryClose" reaching the
    // Arabic interface is the defect this catches.
    final identifier = RegExp(r'^[A-Za-z][A-Za-z0-9_]*$');
    final offenders = <String>[];
    for (final entry in AppStrings.arabic.entries) {
      final value = entry.value.trim();
      if (!identifier.hasMatch(value)) continue;
      if (_allowedLatin.contains(value)) continue;
      offenders.add('${entry.key}: $value');
    }
    expect(offenders, isEmpty, reason: offenders.join(', '));
  });
}
