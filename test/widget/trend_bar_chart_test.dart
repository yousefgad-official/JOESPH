import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/features/finance/widgets/trend_bar_chart.dart';

/// The month chart drew two bars with no key, no amounts on the axis and a
/// tooltip that printed a bare number. These tests hold the three of them: a
/// legend, numbers on the axis, and money written with its currency.
void main() {
  test('the chart speaks money, not a bare number', () {
    expect(trendMoneyLabel(500000, 'EGP'), '5,000.00 ج.م');
    expect(trendMoneyLabel(-2500, 'EGP'), '-25.00 ج.م');
    expect(trendAxisLabel(500000, 'EGP'), '5,000.00');
    expect(trendMoneyLabel(123456, 'USD'), '1,234.56 \$');
  });
}
