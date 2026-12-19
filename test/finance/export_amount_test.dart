import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/format/money.dart';

/// The CSV and the spreadsheet carry the amount the user was shown.
///
/// Both used to divide the minor units by 100 as a double, which is the same
/// binary rounding the money type exists to avoid: 1.005 reads as 1.00 and a
/// cell can disagree with the screen by a piastre.
void main() {
  test('the exported amount is built from the integer, not a division', () {
    expect(const Money(127550, 'EGP').amountText, '1275.50');
    expect(const Money(100, 'EGP').amountText, '1.00');
    expect(const Money(5, 'EGP').amountText, '0.05');
    expect(const Money(-2500, 'EGP').amountText, '-25.00');
    expect(const Money(1005, 'EGP').amountText, '10.05');
    expect(const Money(1005, 'EGP').amount, 10.05);
  });
}
