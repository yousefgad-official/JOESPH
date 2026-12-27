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

  static String monthShort(DateTime value, String locale) => locale == 'ar'
      ? arabicMonths[value.month - 1]
      : DateFormat.MMM('en').format(value);

  static String dayMonth(DateTime value, String locale) => locale == 'ar'
      ? '${Numerals.of('${value.day}', isArabic: true)} ${arabicMonths[value.month - 1]}'
      : DateFormat('d MMM', 'en').format(value);

  static String fullDate(DateTime value, String locale) => locale == 'ar'
      ? '${arabicWeekdays[value.weekday - 1]}، '
            '${Numerals.of('${value.day}', isArabic: true)} '
            '${arabicMonths[value.month - 1]} '
            '${Numerals.of('${value.year}', isArabic: true)}'
      : DateFormat.yMMMEd('en').format(value);

  /// The app's one clock: twelve hours with a meridiem, never 00-23.
  ///
  /// The owner's rule is that every time on every screen reads as a person says
  /// it — «١:٣٠ م», «١٢:١٥ ص» — so a screen that needs a time calls this instead
  /// of formatting one of its own, and there is one place to change it.
  static String time(DateTime value, String locale) {
    // Formatted with the English pattern and then written in the screen's own
    // words: this needs no locale data loaded, so the same clock works in a
    // test and on the device.
    final isArabic = locale == 'ar';
    final base = DateFormat('h:mm a', 'en').format(value);
    final written = isArabic
        ? base.replaceAll('AM', 'ص').replaceAll('PM', 'م')
        : base;
    return Numerals.of(written, isArabic: isArabic);
  }

  /// The same clock for an hour and a minute, so a picker's value reads like
  /// every other time in the app instead of following the device's 24-hour
  /// setting.
  static String timeOfDay(int hour, int minute, String locale) =>
      time(DateTime(2000, 1, 1, hour, minute), locale);

  /// The meridiem alone, when a screen draws the hour and the half separately.
  static String meridiem(DateTime value, String locale) => value.hour < 12
      ? (locale == 'ar' ? 'ص' : 'AM')
      : (locale == 'ar' ? 'م' : 'PM');

  /// A time without the app's digits applied, for a caller that formats the
  /// number itself.
  static String timePattern(DateTime value) =>
      DateFormat('h:mm a', 'en').format(value);
}
