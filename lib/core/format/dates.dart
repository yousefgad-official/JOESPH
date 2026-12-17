import 'package:intl/intl.dart';

/// Date helpers that keep month arithmetic in one place.
class Dates {
  const Dates._();

  static DateTime startOfMonth(DateTime value) =>
      DateTime(value.year, value.month);

  static DateTime endOfMonth(DateTime value) =>
      DateTime(value.year, value.month + 1).subtract(const Duration(days: 1));

  static DateTime startOfDay(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// Stable key for a budget period, for example "2026-12".
  static String periodKey(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}';

  static DateTime? parsePeriodKey(String key) {
    final parts = key.split('-');
    if (parts.length != 2) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null || month < 1 || month > 12) return null;
    return DateTime(year, month);
  }

  /// Months back from [from], used by the six-month trend chart.
  static List<DateTime> lastMonths(DateTime from, int count) {
    final months = <DateTime>[];
    for (var i = count - 1; i >= 0; i--) {
      months.add(DateTime(from.year, from.month - i));
    }
    return months;
  }

  static String monthYear(DateTime value, String locale) =>
      DateFormat.yMMMM(locale).format(value);

  static String monthShort(DateTime value, String locale) =>
      DateFormat.MMM(locale).format(value);

  static String dayMonth(DateTime value, String locale) =>
      DateFormat('d MMM', locale).format(value);

  static String fullDate(DateTime value, String locale) =>
      DateFormat.yMMMEd(locale).format(value);

  static String time(DateTime value, String locale) =>
      DateFormat.Hm(locale).format(value);
}
