import 'package:intl/intl.dart';

import 'numerals.dart';

/// Date helpers that keep month arithmetic in one place.
class Dates {
  const Dates._();

  static DateTime startOfMonth(DateTime value) =>
      DateTime(value.year, value.month);

  static DateTime startOfDay(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// Weeks start on Saturday here, which is how the calendar reads in Egypt.
  static DateTime startOfWeek(DateTime value) {
    final day = startOfDay(value);
    final delta = (day.weekday - DateTime.saturday) % 7;
    return day.subtract(Duration(days: delta));
  }

  /// Stable key for a single day, for example "2026-12-17". Used as the key for
  /// anything that resets daily.
  static String dayKey(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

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

  /// Arabic month names. The digits follow the screen: an Arabic screen writes
  /// them in Arabic-Indic form, which is what [Numerals] does at the end of
  /// every helper here. Storage keys stay Latin.
  static const List<String> arabicMonths = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static const List<String> arabicWeekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static String monthYear(DateTime value, String locale) => locale == 'ar'
      ? '${arabicMonths[value.month - 1]} ${Numerals.of('${value.year}', isArabic: true)}'
      : DateFormat.yMMMM('en').format(value);

  static String monthShort(DateTime value, String locale) =>
      locale == 'ar' ? arabicMonths[value.month - 1] : DateFormat.MMM('en').format(value);

  static String dayMonth(DateTime value, String locale) => locale == 'ar'
      ? '${Numerals.of('${value.day}', isArabic: true)} ${arabicMonths[value.month - 1]}'
      : DateFormat('d MMM', 'en').format(value);

  static String fullDate(DateTime value, String locale) => locale == 'ar'
      ? '${arabicWeekdays[value.weekday - 1]}، '
            '${Numerals.of('${value.day}', isArabic: true)} '
            '${arabicMonths[value.month - 1]} '
            '${Numerals.of('${value.year}', isArabic: true)}'
      : DateFormat.yMMMEd('en').format(value);

  static String time(DateTime value, String locale) =>
      Numerals.of(DateFormat.Hm(locale).format(value), isArabic: locale == 'ar');
}
