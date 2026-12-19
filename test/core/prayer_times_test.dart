import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/prayer/prayer_times.dart';

/// Minutes between two times, for a readable tolerance check.
int _diff(DateTime a, DateTime b) => a.difference(b).inMinutes.abs();

void main() {
  test('Al Mansurah times match the published timetable for 17 Dec 2026', () {
    // Reference: Aladhan API, Egyptian General Authority method (19.5/17.5),
    // 31.0409N 31.3785E: Fajr 05:13, Sunrise 06:46, Dhuhr 11:51, Asr 14:36,
    // Maghrib 16:55, Isha 18:19 (UTC+2).
    final times = computePrayerTimes(
      date: DateTime(2026, 12, 17),
      latitude: 31.0409,
      longitude: 31.3785,
      utcOffset: const Duration(hours: 2),
    );

    expect(_diff(times.fajr, DateTime(2026, 12, 17, 5, 13)), lessThanOrEqualTo(3));
    expect(_diff(times.sunrise, DateTime(2026, 12, 17, 6, 46)), lessThanOrEqualTo(3));
    expect(_diff(times.dhuhr, DateTime(2026, 12, 17, 11, 51)), lessThanOrEqualTo(3));
    expect(_diff(times.asr, DateTime(2026, 12, 17, 14, 36)), lessThanOrEqualTo(4));
    expect(_diff(times.maghrib, DateTime(2026, 12, 17, 16, 55)), lessThanOrEqualTo(3));
    expect(_diff(times.isha, DateTime(2026, 12, 17, 18, 19)), lessThanOrEqualTo(3));
  });

  test('a high-latitude summer day stays close to the published times', () {
    // London, 17 Jun 2026, Muslim World League: 02:30, 04:43, 13:01, 17:24,
    // 21:20, 23:26 (UTC+1).
    final times = computePrayerTimes(
      date: DateTime(2026, 6, 17),
      latitude: 51.5074,
      longitude: -0.1278,
      utcOffset: const Duration(hours: 1),
      method: PrayerMethod.muslimWorldLeague,
    );

    expect(_diff(times.fajr, DateTime(2026, 6, 17, 2, 30)), lessThanOrEqualTo(5));
    expect(_diff(times.isha, DateTime(2026, 6, 17, 23, 26)), lessThanOrEqualTo(5));
    expect(_diff(times.sunrise, DateTime(2026, 6, 17, 4, 43)), lessThanOrEqualTo(3));
    expect(_diff(times.dhuhr, DateTime(2026, 6, 17, 13, 1)), lessThanOrEqualTo(3));
    expect(_diff(times.maghrib, DateTime(2026, 6, 17, 21, 20)), lessThanOrEqualTo(3));
  });

  test('the open prayer window follows the clock', () {
    final times = computePrayerTimes(
      date: DateTime(2026, 12, 17),
      latitude: 31.0409,
      longitude: 31.3785,
      utcOffset: const Duration(hours: 2),
    );

    expect(times.current(DateTime(2026, 12, 17, 5, 30))?.name, 'fajr');
    expect(times.current(DateTime(2026, 12, 17, 12, 30))?.name, 'dhuhr');
    expect(times.current(DateTime(2026, 12, 17, 15, 0))?.name, 'asr');
    expect(times.current(DateTime(2026, 12, 17, 17, 30))?.name, 'maghrib');
    expect(times.current(DateTime(2026, 12, 17, 19, 0))?.name, 'isha');
  });

  test('the Hijri date is the tabular one, one day off the announced date', () {
    // 17 Dec 2026 is 8 Rajab 1448 in the announced calendar. This app computes
    // the tabular calendar, which lands on 7 Rajab, and the screen says the two
    // can differ by a day. What must not happen is a two-day gap, which is what
    // a truncated fractional Julian day produces.
    final hijri = toHijri(DateTime(2026, 12, 17));
    expect(hijri.year, 1448);
    expect(hijri.month, 7);
    expect(hijri.day, 7);
    expect((hijri.day - 8).abs(), lessThanOrEqualTo(1));
    expect(hijri.label, contains('رجب'));
  });

  test('the Qibla bearing from Al Mansurah points south-east', () {
    final bearing = qiblaBearing(latitude: 31.0409, longitude: 31.3785);
    // Cairo and Mansurah face roughly 136 degrees.
    expect(bearing, closeTo(136, 4));
    expect(compassLabel(bearing), 'جنوب-شرق');
  });

  // The card said "الشروق" all night, after midnight and before dawn, because
  // the loop that chose the next prayer started at the second entry and never
  // looked at Fajr. These three times are the whole window: before dawn, after
  // dawn, and after the last prayer.
  group('the next moment on the prayer card', () {
    final entries = <({String label, DateTime time})>[
      (label: 'الفجر', time: DateTime(2026, 12, 19, 5, 13)),
      (label: 'الشروق', time: DateTime(2026, 12, 19, 6, 46)),
      (label: 'الظهر', time: DateTime(2026, 12, 19, 11, 52)),
      (label: 'العصر', time: DateTime(2026, 12, 19, 14, 40)),
      (label: 'المغرب', time: DateTime(2026, 12, 19, 16, 58)),
      (label: 'العشاء', time: DateTime(2026, 12, 19, 18, 22)),
    ];
    final tomorrowFajr = DateTime(2026, 12, 20, 5, 14);

    test('01:43 is still before Fajr, so Fajr is the next prayer', () {
      final next = nextPrayerMoment(
        entries: entries,
        now: DateTime(2026, 12, 19, 1, 43),
        fajrLabel: 'الفجر',
        tomorrowFajr: tomorrowFajr,
      );
      expect(next.label, 'الفجر');
      expect(next.time, DateTime(2026, 12, 19, 5, 13));
    });

    // Sunrise is in the day, but it is not a prayer: the card must name the
    // next prayer, or the times read as wrong.
    final prayers = <({String label, DateTime time})>[
      for (final entry in entries)
        if (entry.label != 'الشروق') entry,
    ];

    test('06:00 is after Fajr and before sunrise, so Dhuhr is next', () {
      final next = nextPrayerMoment(
        entries: prayers,
        now: DateTime(2026, 12, 19, 6, 0),
        fajrLabel: 'الفجر',
        tomorrowFajr: tomorrowFajr,
      );
      expect(next.label, 'الظهر');
      expect(next.time, DateTime(2026, 12, 19, 11, 52));
    });

    test('one minute before Fajr the next prayer is Fajr, not the one after', () {
      final next = nextPrayerMoment(
        entries: prayers,
        now: DateTime(2026, 12, 19, 5, 12),
        fajrLabel: 'الفجر',
        tomorrowFajr: tomorrowFajr,
      );
      expect(next.label, 'الفجر');
      expect(next.time, DateTime(2026, 12, 19, 5, 13));
    });

    test('between two prayers the next prayer is the one ahead', () {
      final next = nextPrayerMoment(
        entries: prayers,
        now: DateTime(2026, 12, 19, 12, 30),
        fajrLabel: 'الفجر',
        tomorrowFajr: tomorrowFajr,
      );
      expect(next.label, 'العصر');
    });

    test('a summer day with +3 keeps the same order and still names a prayer', () {
      final july = computePrayerTimes(
        date: DateTime(2026, 7, 15),
        latitude: 31.0409,
        longitude: 31.3785,
        utcOffset: const Duration(hours: 3),
      );
      final summerPrayers = <({String label, DateTime time})>[
        (label: 'الفجر', time: july.fajr),
        (label: 'الظهر', time: july.dhuhr),
        (label: 'العصر', time: july.asr),
        (label: 'المغرب', time: july.maghrib),
        (label: 'العشاء', time: july.isha),
      ];
      final next = nextPrayerMoment(
        entries: summerPrayers,
        now: DateTime(2026, 7, 15, 6, 0),
        fajrLabel: 'الفجر',
        tomorrowFajr: computePrayerTimes(
          date: DateTime(2026, 7, 16),
          latitude: 31.0409,
          longitude: 31.3785,
          utcOffset: const Duration(hours: 3),
        ).fajr,
      );
      expect(next.label, 'الظهر');
      expect(july.fajr.isBefore(july.dhuhr), isTrue);
      expect(july.maghrib.isBefore(july.isha), isTrue);
    });

    test('23:00 is after the last prayer, so tomorrow Fajr is next', () {
      final next = nextPrayerMoment(
        entries: entries,
        now: DateTime(2026, 12, 19, 23, 0),
        fajrLabel: 'الفجر',
        tomorrowFajr: tomorrowFajr,
      );
      expect(next.label, 'الفجر');
      expect(next.time, tomorrowFajr);
    });
  });
}
