import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/domain/models/dashboard_layout.dart';

void main() {
  const a = DashboardWidget.balance;
  const b = DashboardWidget.monthFlow;
  const c = DashboardWidget.recentTransactions;
  const d = DashboardWidget.budgetLeft;

  const layout = DashboardLayout(order: [a, b, c, d], hidden: {});

  test('dragging a card downwards lands where the list dropped it', () {
    // Taking the first card out shifts everything after it down one place.
    expect(layout.move(0, 2).order, [b, a, c, d]);
    expect(layout.move(0, 3).order, [b, c, a, d]);
  });

  test('dragging a card upwards is unchanged', () {
    expect(layout.move(3, 0).order, [d, a, b, c]);
    expect(layout.move(2, 1).order, [a, c, b, d]);
  });

  test('a drop past the end still lands on the end', () {
    expect(layout.move(0, 4).order, [b, c, d, a]);
  });
}
