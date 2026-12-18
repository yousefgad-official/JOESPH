import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A recurring rule carries its own currency. The list used the app's currency
/// setting instead, so a rule written in dollars showed the pound symbol after
/// the user switched the app currency.
void main() {
  test('the rule list formats each rule in its own currency', () {
    final source = File('lib/features/finance/extras_tabs.dart').readAsStringSync();

    expect(
      source,
      contains('Money(rule.amountMinor, rule.currency)'),
      reason: 'the row must read the rule, not the settings',
    );
    expect(
      source,
      isNot(contains('Money(rule.amountMinor, currency)')),
    );
  });
}
