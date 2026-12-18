/// The cards the home screen can show, in the order the user put them.
enum DashboardWidget {
  balance,
  monthFlow,
  recentTransactions,
  budgetLeft,
  upcomingBills,
  debts,
  goals,
  tasksToday,
  calendarToday,
  medications,
  adhkar,
  habits,
  notes,
  files,
}

/// Which home cards are shown, and in what order.
///
/// Kept as a plain value so a widget can hold it, tests can compare it, and the
/// settings file stays readable.
class DashboardLayout {
  const DashboardLayout({required this.order, required this.hidden});

  final List<DashboardWidget> order;
  final Set<DashboardWidget> hidden;

  /// The order a fresh install starts with: money first, then the day, then the
  /// rest.
  static const DashboardLayout defaults = DashboardLayout(
    order: [
      DashboardWidget.balance,
      DashboardWidget.monthFlow,
      DashboardWidget.budgetLeft,
      DashboardWidget.recentTransactions,
      DashboardWidget.tasksToday,
      DashboardWidget.calendarToday,
      DashboardWidget.upcomingBills,
      DashboardWidget.debts,
      DashboardWidget.goals,
      DashboardWidget.medications,
      DashboardWidget.adhkar,
      DashboardWidget.habits,
      DashboardWidget.notes,
      DashboardWidget.files,
    ],
    hidden: {
      // A fresh install has no debts, goals or medication yet; the user turns
      // these on when they have something to put in them.
      DashboardWidget.debts,
      DashboardWidget.goals,
      DashboardWidget.medications,
    },
  );

  /// The cards to draw, in order.
  List<DashboardWidget> get visible => [
    for (final widget in order)
      if (!hidden.contains(widget)) widget,
  ];

  bool isVisible(DashboardWidget widget) => !hidden.contains(widget);

  DashboardLayout toggle(DashboardWidget widget) {
    final next = {...hidden};
    if (!next.remove(widget)) next.add(widget);
    return DashboardLayout(order: order, hidden: next);
  }

  /// Moves the card at [from] to [to], the way a reorderable list reports it.
  DashboardLayout move(int from, int to) {
    if (from < 0 || from >= order.length) return this;
    final next = [...order];
    final card = next.removeAt(from);
    // The list reports where the card should land before it is taken out, so a
    // move downwards is one place short once it has been.
    final target = to > from ? to - 1 : to;
    next.insert(target.clamp(0, next.length), card);
    return DashboardLayout(order: next, hidden: hidden);
  }

  /// Rebuilds the layout from saved JSON, dropping anything the app no longer
  /// knows and adding cards that appeared since the file was written.
  factory DashboardLayout.fromJson(Map<String, dynamic> json) {
    final savedOrder = <DashboardWidget>[];
    final rawOrder = json['order'];
    if (rawOrder is List) {
      for (final name in rawOrder) {
        final card = _byName(name);
        if (card != null && !savedOrder.contains(card)) savedOrder.add(card);
      }
    }
    for (final card in defaults.order) {
      if (!savedOrder.contains(card)) savedOrder.add(card);
    }
    final savedHidden = <DashboardWidget>{};
    final rawHidden = json['hidden'];
    if (rawHidden is List) {
      for (final name in rawHidden) {
        final card = _byName(name);
        if (card != null) savedHidden.add(card);
      }
    }
    return DashboardLayout(order: savedOrder, hidden: savedHidden);
  }

  Map<String, dynamic> toJson() => {
    'order': [for (final card in order) card.name],
    'hidden': [for (final card in hidden) card.name],
  };

  static DashboardWidget? _byName(Object? name) {
    for (final card in DashboardWidget.values) {
      if (card.name == name) return card;
    }
    return null;
  }
}
