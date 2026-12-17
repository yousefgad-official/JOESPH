import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/domain/budget_alerts.dart';
import 'package:joesph/domain/models/budget.dart';

Budget budget({String id = 'b1', String? categoryId, int limit = 1000}) {
  final at = DateTime(2026, 12, 1);
  return Budget(
    id: id,
    periodKey: '2026-12',
    categoryId: categoryId,
    limitMinor: limit,
    currency: 'EGP',
    createdAt: at,
    updatedAt: at,
  );
}

BudgetProgress progress({String id = 'b1', int spent = 0, String? label}) {
  return BudgetProgress(
    budget: budget(id: id, categoryId: label == null ? null : 'c-$id'),
    spentMinor: spent,
    categoryLabel: label,
  );
}

void main() {
  const period = '2026-12';

  test('nothing is reported while a budget is under half', () {
    final alerts = BudgetAlertEngine.newlyCrossed(
      progress: [progress(spent: 499)],
      previous: const BudgetAlertState(periodKey: period, levels: {}),
      overallLabel: 'ميزانية عامة',
    );
    expect(alerts, isEmpty);
  });

  test('crossing half is reported once with its percentage', () {
    final first = BudgetAlertEngine.newlyCrossed(
      progress: [progress(spent: 520)],
      previous: const BudgetAlertState(periodKey: period, levels: {}),
      overallLabel: 'ميزانية عامة',
    );
    expect(first, hasLength(1));
    expect(first.single.level, BudgetAlertLevel.at50);
    expect(first.single.percent, 52);
    expect(first.single.label, 'ميزانية عامة');

    final state = BudgetAlertEngine.stateAfter(
      progress: [progress(spent: 520)],
      previous: const BudgetAlertState(periodKey: period, levels: {}),
      periodKey: period,
    );
    final again = BudgetAlertEngine.newlyCrossed(
      progress: [progress(spent: 530)],
      previous: state,
      overallLabel: 'ميزانية عامة',
    );
    expect(again, isEmpty, reason: 'the same threshold must not repeat');
  });

  test('a higher threshold later is reported, a lower one is not', () {
    final state = BudgetAlertState(periodKey: period, levels: {'b1': 2});
    final alerts = BudgetAlertEngine.newlyCrossed(
      progress: [progress(spent: 950)],
      previous: state,
      overallLabel: 'ميزانية عامة',
    );
    expect(alerts.single.level, BudgetAlertLevel.at90);
  });

  test('an overspent budget reports the exceeded level with its category', () {
    final alerts = BudgetAlertEngine.newlyCrossed(
      progress: [progress(spent: 1320, label: 'طعام')],
      previous: const BudgetAlertState(periodKey: period, levels: {'b1': 3}),
      overallLabel: 'ميزانية عامة',
    );
    expect(alerts.single.level, BudgetAlertLevel.exceeded);
    expect(alerts.single.percent, 132);
    expect(alerts.single.label, 'طعام');
  });

  test('several budgets are ordered by how badly they are over', () {
    final alerts = BudgetAlertEngine.newlyCrossed(
      progress: [
        progress(id: 'a', spent: 520),
        progress(id: 'b', spent: 1010),
        progress(id: 'c', spent: 780),
      ],
      previous: const BudgetAlertState(periodKey: period, levels: {}),
      overallLabel: 'ميزانية عامة',
    );
    expect(alerts.map((alert) => alert.budgetId), ['b', 'c', 'a']);
  });

  test('state survives a round trip and resets with a new period', () {
    const state = BudgetAlertState(
      periodKey: period,
      levels: {'b1': 3, 'b2': 1},
    );
    final decoded = BudgetAlertState.decode(
      state.encode(),
      periodKey: period,
    );
    expect(decoded.levels, {'b1': 3, 'b2': 1});

    final nextMonth = BudgetAlertState.decode(
      state.encode(),
      periodKey: '2027-01',
    );
    expect(nextMonth.levels, isEmpty);
    expect(nextMonth.levelFor('b1'), 0);
  });

  test('a damaged or empty value reads as nothing reported', () {
    expect(BudgetAlertState.decode(null, periodKey: period).levels, isEmpty);
    expect(BudgetAlertState.decode('not json', periodKey: period).levels, isEmpty);
    expect(BudgetAlertState.decode('[]', periodKey: period).levels, isEmpty);
  });
}
