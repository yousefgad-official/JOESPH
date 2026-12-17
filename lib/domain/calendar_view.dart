import '../core/format/dates.dart';

/// The four calendar views the specification asks for.
enum CalendarViewMode { day, week, month, year }

extension CalendarViewRange on CalendarViewMode {
  /// The half-open range of time this view has to read events for.
  (DateTime, DateTime) rangeFor({
    required DateTime selected,
    required DateTime month,
  }) {
    switch (this) {
      case CalendarViewMode.day:
        final start = Dates.startOfDay(selected);
        return (start, start.add(const Duration(days: 1)));
      case CalendarViewMode.week:
        final start = Dates.startOfWeek(selected);
        return (start, start.add(const Duration(days: 7)));
      case CalendarViewMode.month:
        final start = Dates.startOfMonth(month);
        return (start, DateTime(start.year, start.month + 1));
      case CalendarViewMode.year:
        return (DateTime(month.year), DateTime(month.year + 1));
    }
  }
}
