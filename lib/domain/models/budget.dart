/// How close a budget is to its limit. The four thresholds are the ones the
/// specification asks for: 50, 75, 90 and 100 percent.
enum BudgetAlertLevel { none, at50, at75, at90, exceeded }

class Budget {
  const Budget({
    required this.id,
    required this.periodKey,
    this.categoryId,
    required this.limitMinor,
    required this.currency,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;

  /// Budget period in the form "2026-12".
  final String periodKey;

  /// Null means an overall budget for the whole month.
  final String? categoryId;
  final int limitMinor;
  final String currency;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isOverall => categoryId == null;

  Budget copyWith({
    String? periodKey,
    String? categoryId,
    bool clearCategory = false,
    int? limitMinor,
    String? currency,
    DateTime? updatedAt,
  }) {
    return Budget(
      id: id,
      periodKey: periodKey ?? this.periodKey,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      limitMinor: limitMinor ?? this.limitMinor,
      currency: currency ?? this.currency,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// A budget with the spending measured against it.
class BudgetProgress {
  const BudgetProgress({
    required this.budget,
    required this.spentMinor,
    this.categoryLabel,
    this.categoryColorHex,
  });

  final Budget budget;
  final int spentMinor;
  final String? categoryLabel;
  final String? categoryColorHex;

  int get limitMinor => budget.limitMinor;

  int get remainingMinor => budget.limitMinor - spentMinor;

  bool get isOverBudget => spentMinor > budget.limitMinor;

  /// Share of the limit already spent, clamped to 0..1 for drawing.
  double get ratio {
    if (budget.limitMinor <= 0) return 0;
    final value = spentMinor / budget.limitMinor;
    if (value < 0) return 0;
    if (value > 1) return 1;
    return value;
  }

  /// Unclamped percentage, so a budget can read 132% when overspent.
  int get percent {
    if (budget.limitMinor <= 0) return 0;
    return (spentMinor * 100 / budget.limitMinor).round();
  }

  BudgetAlertLevel get level {
    // Measured on the unrounded share, so 49.99% is not reported as 50%.
    final value = budget.limitMinor <= 0
        ? 0.0
        : spentMinor * 100 / budget.limitMinor;
    if (value >= 100) return BudgetAlertLevel.exceeded;
    if (value >= 90) return BudgetAlertLevel.at90;
    if (value >= 75) return BudgetAlertLevel.at75;
    if (value >= 50) return BudgetAlertLevel.at50;
    return BudgetAlertLevel.none;
  }
}
