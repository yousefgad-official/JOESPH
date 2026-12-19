import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/prayer/prayer_times.dart';

void main() {
  test('the same day with the emulator zone (UTC)', () {
    final times = computePrayerTimes(
      date: DateTime(2026, 12, 19),
      latitude: 31.0409,
      longitude: 31.3785,
      utcOffset: Duration.zero,
      method: PrayerMethod.egyptian,
    );
    String hm(DateTime t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    // ignore: avoid_print
    print('UTC_FAJR ${hm(times.fajr)} UTC_SUNRISE ${hm(times.sunrise)} '
        'UTC_DHUHR ${hm(times.dhuhr)} UTC_ASR ${hm(times.asr)} '
        'UTC_MAGHRIB ${hm(times.maghrib)} UTC_ISHA ${hm(times.isha)}');
  });
}
