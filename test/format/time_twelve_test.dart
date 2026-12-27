import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:joesph/core/format/dates.dart';

void main() {
  // The app initialises the date data at startup; a test has to say so.
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
  });

  test('the clock is twelve hours in both languages', () {
    final afternoon = DateTime(2026, 12, 27, 13, 30);
    final justAfterMidnight = DateTime(2026, 12, 27, 0, 15);
    final noon = DateTime(2026, 12, 27, 12, 0);
    expect(Dates.time(afternoon, 'ar'), '1:30 م');
    expect(Dates.time(justAfterMidnight, 'ar'), '12:15 ص');
    expect(Dates.time(noon, 'ar'), '12:00 م');
    expect(Dates.time(afternoon, 'en'), '1:30 PM');
    expect(Dates.time(justAfterMidnight, 'en'), '12:15 AM');
  });
}
