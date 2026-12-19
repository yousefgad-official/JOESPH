import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/notifications/notification_service.dart';
import '../../domain/budget_alerts.dart';
import '../../domain/models/budget.dart';
import '../common/toast.dart';

/// Speaks up once each time a budget crosses one of the four thresholds: an
/// in-app pill while the user is here, and a system notification when they
/// have allowed notifications. The reported level is remembered per period, so
/// the same threshold never fires twice in a month.
class BudgetAlertWatcher extends ConsumerStatefulWidget {
  const BudgetAlertWatcher({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<BudgetAlertWatcher> createState() => _BudgetAlertWatcherState();
}

class _BudgetAlertWatcherState extends ConsumerState<BudgetAlertWatcher> {
  bool _checking = false;

  Future<void> _check(List<BudgetProgress> progress) async {
    if (_checking || progress.isEmpty) return;
    _checking = true;
    try {
      final periodKey = ref.read(currentPeriodKeyProvider);
      final repository = ref.read(budgetAlertRepositoryProvider);
      final strings = context.strings;
      final previous = await repository.read(periodKey: periodKey);
      final alerts = BudgetAlertEngine.newlyCrossed(
        progress: progress,
        previous: previous,
        overallLabel: strings.t(L.budgetOverall),
      );
      await repository.write(
        BudgetAlertEngine.stateAfter(
          progress: progress,
          previous: previous,
          periodKey: periodKey,
        ),
      );
      if (alerts.isEmpty || !mounted) return;
      final body = _bodyFor(strings, alerts);
      showToast(context, body);
      await _notify(
        budgetId: alerts.first.budgetId,
        periodKey: periodKey,
        body: body,
        strings: strings,
      );
    } finally {
      _checking = false;
    }
  }

  String _bodyFor(AppStrings strings, List<BudgetAlert> alerts) {
    // This text is built here and drawn by a toast, which does not convert
    // anything: the digits have to be converted where the string is made, or
    // the pill reads «باقي 10% … (93%)» on an Arabic screen.
    String n(Object value) =>
        Numerals.of('$value', isArabic: strings.isArabic);
    if (alerts.length > 1) {
      return '${strings.t(L.budgetAlertMany)} · ${n(alerts.length)}';
    }
    final alert = alerts.first;
    return '${n(strings.t(_levelKey(alert.level)))}: ${n(alert.label)} '
        '(${n(alert.percent)}%)';
  }

  String _levelKey(BudgetAlertLevel level) {
    return switch (level) {
      BudgetAlertLevel.at50 => L.budgetLevel50,
      BudgetAlertLevel.at75 => L.budgetLevel75,
      BudgetAlertLevel.at90 => L.budgetLevel90,
      BudgetAlertLevel.exceeded => L.budgetLevel100,
      BudgetAlertLevel.none => L.budgetAlertTitle,
    };
  }

  Future<void> _notify({
    required String budgetId,
    required String periodKey,
    required String body,
    required AppStrings strings,
  }) async {
    try {
      final permissions = await NotificationService.check();
      if (!permissions.notificationsGranted) return;
      await NotificationService.showNow(
        id: stableNotificationId('budget:$periodKey:$budgetId'),
        title: strings.t(L.budgetAlertTitle),
        body: body,
        kind: NotificationKind.finance,
      );
    } catch (_) {
      // The pill already told the user. A platform that refuses the
      // notification must not take the app down with it.
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<List<BudgetProgress>>(budgetProgressProvider, (previous, next) {
      // The first read is the baseline, not a crossing.
      if (previous == null) return;
      _check(next);
    });
    return widget.child;
  }
}
