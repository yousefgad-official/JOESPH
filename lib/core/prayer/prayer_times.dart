import 'dart:math' as math;

/// Prayer times worked out on the device from the sun's position, so the app
/// needs no server and no network. The numbers follow the same formulas as the
/// long-standing PrayTimes reference implementation.
///
/// This is a calculation, not an announcement from a mosque: the app says so
/// wherever it shows these times, because a local authority can differ by a few
/// minutes.
class PrayerTimes {
  const PrayerTimes({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.methodLabel,
  });

  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;

  /// Which angles produced these times, shown next to them.
  final String methodLabel;

  /// The prayer whose window is open at [now], and when it ends.
  ({String name, DateTime starts, DateTime ends})? current(DateTime now) {
    final windows = [
      (name: 'fajr', starts: fajr, ends: sunrise),
      (name: 'dhuhr', starts: dhuhr, ends: asr),
      (name: 'asr', starts: asr, ends: maghrib),
      (name: 'maghrib', starts: maghrib, ends: isha),
      (name: 'isha', starts: isha, ends: fajr.add(const Duration(days: 1))),
    ];
    for (final window in windows) {
      if (!now.isBefore(window.starts) && now.isBefore(window.ends)) {
        return window;
      }
    }
    return null;
  }
}

/// The next moment still ahead in [entries], or [tomorrowFajr] once the day's
/// list has run out.
///
/// Fajr is the first entry and has to be looked at: the loop that picked the
/// next prayer used to start at the second one, so every night between midnight
/// and dawn the card announced sunrise while Fajr was still ahead of it.
({String label, DateTime time}) nextPrayerMoment({
  required Iterable<({String label, DateTime time})> entries,
  required DateTime now,
  required String fajrLabel,
  required DateTime tomorrowFajr,
}) {
  for (final entry in entries) {
    if (entry.time.isAfter(now)) {
      return (label: entry.label, time: entry.time);
    }
  }
  return (label: fajrLabel, time: tomorrowFajr);
}

/// The angles that define Fajr and Isha. Defaults are the Egyptian General
/// Authority of Survey, which is what a user in Egypt expects.
class PrayerMethod {
  const PrayerMethod(this.label, this.fajrAngle, this.ishaAngle);

  final String label;
  final double fajrAngle;
  final double ishaAngle;

  static const egyptian = PrayerMethod('الهيئة المصرية العامة للمساحة', 19.5, 17.5);
  static const muslimWorldLeague = PrayerMethod('رابطة العالم الإسلامي', 18, 17);
  static const ummAlQura = PrayerMethod('أم القرى', 18.5, 18.5);
  static const karachi = PrayerMethod('جامعة العلوم الإسلامية بكراتشي', 18, 18);
  static const northAmerica = PrayerMethod('ISNA', 15, 15);

  static const all = [egyptian, muslimWorldLeague, ummAlQura, karachi, northAmerica];
}

double _dtr(double degrees) => degrees * math.pi / 180;
double _rtd(double radians) => radians * 180 / math.pi;

double _fixAngle(double angle) {
  final wrapped = angle - 360 * (angle / 360).floorToDouble();
  return wrapped;
}

double _fixHour(double hour) {
  final wrapped = hour - 24 * (hour / 24).floorToDouble();
  return wrapped;
}

double _julianDay(int year, int month, int day) {
  var y = year;
  var m = month;
  if (m <= 2) {
    y -= 1;
    m += 12;
  }
  final a = (y / 100).floorToDouble();
  final b = 2 - a + (a / 4).floorToDouble();
  return (365.25 * (y + 4716)).floorToDouble() +
      (30.6001 * (m + 1)).floorToDouble() +
      day +
      b -
      1524.5;
}

({double declination, double equation}) _sunPosition(double julianDay) {
  final d = julianDay - 2451545.0;
  final g = _fixAngle(357.529 + 0.98560028 * d);
  final q = _fixAngle(280.459 + 0.98564736 * d);
  final l = _fixAngle(q + 1.915 * math.sin(_dtr(g)) + 0.020 * math.sin(_dtr(2 * g)));
  final e = 23.439 - 0.00000036 * d;
  final ra = _rtd(math.atan2(math.cos(_dtr(e)) * math.sin(_dtr(l)), math.cos(_dtr(l)))) / 15;
  final declination = _rtd(math.asin(math.sin(_dtr(e)) * math.sin(_dtr(l))));
  final equation = q / 15 - _fixHour(ra);
  return (declination: declination, equation: equation);
}

/// Computes the five prayers plus sunrise for one local calendar day.
PrayerTimes computePrayerTimes({
  required DateTime date,
  required double latitude,
  required double longitude,
  required Duration utcOffset,
  PrayerMethod method = PrayerMethod.egyptian,
}) {
  final timezone = utcOffset.inMinutes / 60.0;
  final jDate = _julianDay(date.year, date.month, date.day) - longitude / (15 * 24);
  const riseSetAngle = 0.833;

  double midDay(double t) {
    final eqt = _sunPosition(jDate + t).equation;
    return _fixHour(12 - eqt);
  }

  double sunAngleTime(double angle, double t, {bool beforeNoon = false}) {
    final declination = _sunPosition(jDate + t).declination;
    final noon = midDay(t);
    final numerator =
        -math.sin(_dtr(angle)) - math.sin(_dtr(declination)) * math.sin(_dtr(latitude));
    final denominator = math.cos(_dtr(declination)) * math.cos(_dtr(latitude));
    final ratio = (numerator / denominator).clamp(-1.0, 1.0);
    final t2 = _rtd(math.acos(ratio)) / 15;
    return noon + (beforeNoon ? -t2 : t2);
  }

  double asrTime(double factor, double t) {
    final declination = _sunPosition(jDate + t).declination;
    final angle = -_rtd(math.atan(1 / (factor + math.tan(_dtr((latitude - declination).abs())))));
    return sunAngleTime(angle, t);
  }

  var times = <double>[5, 5, 6, 12, 12, 13, 18, 18];

  for (var pass = 0; pass < 3; pass++) {
    final portions = times.map((t) => t / 24).toList();
    times = [
      sunAngleTime(method.fajrAngle, portions[1], beforeNoon: true),
      sunAngleTime(method.fajrAngle, portions[1], beforeNoon: true),
      sunAngleTime(riseSetAngle, portions[2], beforeNoon: true),
      midDay(portions[3]),
      asrTime(1, portions[4]),
      sunAngleTime(riseSetAngle, portions[5]),
      sunAngleTime(riseSetAngle, portions[6]),
      sunAngleTime(method.ishaAngle, portions[7]),
    ];
  }

  // At high latitudes in summer the sun never dips far enough for the Fajr or
  // Isha angle. Published timetables then fall back to a portion of the night;
  // the angle-based portion (angle/60 of the night) is the rule the Aladhan
  // service applies for the same methods, so the app matches it.
  double nightPortion(double angle, double nightHours) => (angle / 60) * nightHours;

  final sunset = times[6];
  final sunrise = times[2];
  final night = sunrise - sunset + 24;
  final fajrPortion = nightPortion(method.fajrAngle, night);
  final ishaPortion = nightPortion(method.ishaAngle, night);
  // Gap between the prayer and its reference: sunrise for Fajr, sunset for
  // Isha. A gap wider than the allowed portion means the sun never reached the
  // angle that day.
  if (sunrise - times[0] > fajrPortion) {
    times[0] = sunrise - fajrPortion;
  }
  if (times[7] - sunset > ishaPortion) {
    times[7] = sunset + ishaPortion;
  }

  DateTime toLocal(double hours) {
    final adjusted = _fixHour(hours + timezone - longitude / 15);
    final totalMinutes = (adjusted * 60).round();
    final base = DateTime(date.year, date.month, date.day);
    return base.add(Duration(minutes: totalMinutes));
  }

  return PrayerTimes(
    fajr: toLocal(times[0]),
    sunrise: toLocal(times[2]),
    dhuhr: toLocal(times[3]),
    asr: toLocal(times[4]),
    maghrib: toLocal(times[6]),
    isha: toLocal(times[7]),
    methodLabel: method.label,
  );
}

/// A Hijri date from the tabular Islamic calendar.
///
/// It is arithmetic, not a sighting: the month can start a day before or after
/// the local announcement, which the app states next to the date.
class HijriDate {
  const HijriDate(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  static const monthNames = [
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  String get label => '$day ${monthNames[month - 1]} $year هـ';

  @override
  String toString() => '$year-$month-$day';
}

HijriDate toHijri(DateTime gregorian) {
  final julian = _julianDay(gregorian.year, gregorian.month, gregorian.day);
  // The reference algorithm takes an integer Julian day number and truncates.
  // _julianDay returns the 0h value, which ends in .5, so the day number is
  // that value plus a half; truncating the fraction instead would land a day
  // early and put the date two days off the announced calendar.
  final julianDayNumber = julian + 0.5;
  var days = (julianDayNumber - 1948440 + 10632).floor();
  final n = ((days - 1) / 10631).floor();
  days = days - 10631 * n + 354;
  final j = ((10985 - days) / 5316).floor() * ((50 * days) / 17719).floor() +
      (days / 5670).floor() * ((43 * days) / 15238).floor();
  days = days -
      ((30 - j) / 15).floor() * ((17719 * j) / 50).floor() -
      (j / 16).floor() * ((15238 * j) / 43).floor() +
      29;
  final month = ((24 * days) / 709).floor();
  final day = days - ((709 * month) / 24).floor();
  final year = 30 * n + j - 30;
  return HijriDate(year, month, day);
}

/// The bearing to the Kaaba in degrees clockwise from true north.
double qiblaBearing({required double latitude, required double longitude}) {
  const kaabaLat = 21.4225;
  const kaabaLng = 39.8262;
  final dLng = _dtr(kaabaLng - longitude);
  final lat1 = _dtr(latitude);
  final lat2 = _dtr(kaabaLat);
  final y = math.sin(dLng);
  final x = math.cos(lat1) * math.tan(lat2) - math.sin(lat1) * math.cos(dLng);
  return (_rtd(math.atan2(y, x)) + 360) % 360;
}

/// Compass names for the eight directions, so the Qibla screen can say
/// "between east and south-east" without the user reading a degree number.
String compassLabel(double bearing) {
  const names = ['شمال', 'شمال-شرق', 'شرق', 'جنوب-شرق', 'جنوب', 'جنوب-غرب', 'غرب', 'شمال-غرب'];
  final index = (((bearing + 22.5) % 360) / 45).floor() % 8;
  return names[index];
}
