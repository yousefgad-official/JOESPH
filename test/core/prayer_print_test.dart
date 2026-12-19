import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/prayer/prayer_times.dart';

/// What the app's own calculation returns for Al Mansurah on the day the
/// screenshot was taken. Printed, so the screen can be compared against it.
void main() {
  test('the day the screenshots were taken', () {
    final times = computePrayerTimes(
      date: DateTime(2026, 12, 19),
      latitude: 31.0409,
      longitude: 31.3785,
      utcOffset: const Duration(hours: 2),
      method: PrayerMethod.egyptian,
    );
    String hm(DateTime t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    // ignore: avoid_print
    print('FAJR ${hm(times.fajr)} SUNRISE ${hm(times.sunrise)} '
        'DHUHR ${hm(times.dhuhr)} ASR ${hm(times.asr)} '
        'MAGHRIB ${hm(times.maghrib)} ISHA ${hm(times.isha)}');
    expect(times.fajr.hour, inInclusiveRange(4, 6));
  });
}
