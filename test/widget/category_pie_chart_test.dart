import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/domain/models/txn.dart';
import 'package:joesph/features/finance/widgets/category_pie_chart.dart';

CategorySpend category(int index, int minor) => CategorySpend(
  categoryId: 'c$index',
  label: 'تصنيف $index',
  colorHex: '#2857EC',
  totalMinor: minor,
);

void main() {
  test('the slices add up to the same total the ring prints', () {
    final spend = [
      for (var i = 0; i < 7; i++) category(i, (7 - i) * 10000),
    ];

    final slices = chartSlices(spend, otherLabel: 'أخرى');

    expect(slices, hasLength(6));
    expect(slices.last.categoryId, otherSliceId);
    expect(slices.last.label, 'أخرى');
    expect(slices.last.totalMinor, 20000 + 10000);
    expect(
      slices.fold<int>(0, (sum, item) => sum + item.totalMinor),
      spend.fold<int>(0, (sum, item) => sum + item.totalMinor),
      reason: 'no spending may disappear from the ring',
    );
  });

  test('five categories or fewer get no other slice', () {
    final spend = [for (var i = 0; i < 5; i++) category(i, 1000)];

    final slices = chartSlices(spend, otherLabel: 'أخرى');

    expect(slices, hasLength(5));
    expect(slices.any((item) => item.categoryId == otherSliceId), isFalse);
  });
}
