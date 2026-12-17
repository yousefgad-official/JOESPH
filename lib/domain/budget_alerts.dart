import 'dart:convert';

import 'models/budget.dart';

/// A budget that has just crossed a threshold the user has not been told
/// about yet in this period.
class BudgetAlert {
  const BudgetAlert({
    required this.budgetId,
    required this.label,
    required this.level,
    required this.percent,
  });

  final String budgetId;
  final String label;
  final BudgetAlertLevel level;
  final int percent;
}

/// Which threshold has already been reported for each budget, for one period.
///
/// Stored as JSON in the settings table, so a restore brings it back with the
/// rest of the data and a new month starts from zero.
class BudgetAlertState {
  const BudgetAlertState({required this.periodKey, required this.levels});

  static const BudgetAlertState empty = BudgetAlertState(
    periodKey: '',
    levels: <String, int>{},
  );

  final String periodKey;

  /// Budget id to the index of [BudgetAlertLevel] already reported.
  final Map<String, int> levels;

  bool covers(String period) => period == periodKey;

  int levelFor(String budgetId) => levels[budgetId] ?? 0;

  static BudgetAlertState decode(String? raw, {required String periodKey}) {
    if (raw == null || raw.trim().isEmpty) {
      return BudgetAlertState(periodKey: periodKey, levels: const {});
    }
    try {
      final data = jsonDecode(raw);
      if (data is! Map) {
        return BudgetAlertState(periodKey: periodKey, levels: const {});
      }
      if (data['period'] != periodKey) {
        // A new month: last month's thresholds say nothing about this one.
        return BudgetAlertState(periodKey: periodKey, levels: const {});
      }
      final levels = <String, int>{};
      final stored = data['levels'];
      if (stored is Map) {
        stored.forEach((key, value) {
          if (key is String && value is int) levels[key] = value;
        });
      }
      return BudgetAlertState(periodKey: periodKey, levels: levels);
    } on FormatException {
      return BudgetAlertState(periodKey: periodKey, levels: const {});
    }
  }

  String encode() => jsonEncode(<String, Object>{
    'period': periodKey,
    'levels': levels,
  });
}

/// Pure alert arithmetic, kept out of the widget so it can be tested alone.
class BudgetAlertEngine {
  const BudgetAlertEngine._();

  /// Alerts worth showing: budgets whose level is above the level already
  /// reported for them in [previous].
  static List<BudgetAlert> newlyCrossed({
    required List<BudgetProgress> progress,
    required BudgetAlertState previous,
    required String overallLabel,
  }) {
    final alerts = <BudgetAlert>[];
    for (final item in progress) {
      final level = item.level.index;
      if (level == BudgetAlertLevel.none.index) continue;
      if (level <= previous.levelFor(item.budget.id)) continue;
      alerts.add(
        BudgetAlert(
          budgetId: item.budget.id,
          label: item.budget.isOverall
              ? overallLabel
              : (item.categoryLabel ?? overallLabel),
          level: item.level,
          percent: item.percent,
        ),
      );
    }
    alerts.sort((a, b) {
      final byLevel = b.level.index.compareTo(a.level.index);
      if (byLevel != 0) return byLevel;
      return b.percent.compareTo(a.percent);
    });
    return alerts;
  }

  /// The state to store after reporting: each budget keeps the highest level
  /// it has reached, so one threshold is reported once per period.
  static BudgetAlertState stateAfter({
    required List<BudgetProgress> progress,
    required BudgetAlertState previous,
    required String periodKey,
  }) {
    final levels = <String, int>{
      if (previous.covers(periodKey)) ...previous.levels,
    };
    for (final item in progress) {
      final level = item.level.index;
      if (level > (levels[item.budget.id] ?? 0)) {
        levels[item.budget.id] = level;
      }
    }
    return BudgetAlertState(periodKey: periodKey, levels: levels);
  }
}
