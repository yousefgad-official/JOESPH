import '../budget_alerts.dart';

/// Remembers which budget thresholds have already been reported this period.
abstract class BudgetAlertRepository {
  Future<BudgetAlertState> read({required String periodKey});

  Future<void> write(BudgetAlertState state);
}
