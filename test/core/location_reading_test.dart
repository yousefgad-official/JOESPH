import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/location/device_location.dart';
import 'package:joesph/core/prayer/prayer_cities.dart';
import 'package:joesph/core/prayer/prayer_location.dart';
import 'package:joesph/core/prayer/prayer_times.dart';
import 'package:joesph/domain/models/app_settings.dart';

/// A device that answers with whatever the test wants, including every way a
/// real one can refuse.
class _FakeService implements LocationService {
  _FakeService(this.answer);

  final LocationAttempt answer;
  int reads = 0;
  int appSettingsOpened = 0;
  int locationSettingsOpened = 0;

  @override
  Future<LocationAttempt> readOnce() async {
    reads += 1;
    return answer;
  }

  @override
  Future<void> openAppSettings() async => appSettingsOpened += 1;

  @override
  Future<void> openLocationSettings() async => locationSettingsOpened += 1;
}

class _FakeNamer implements PlaceNamer {
  _FakeNamer(this.name);

  final String? name;
  double? lastLatitude;
  double? lastLongitude;

  @override
  Future<String?> cityNameFor(double latitude, double longitude) async {
    lastLatitude = latitude;
    lastLongitude = longitude;
    return name;
  }
}

const _mansoura = LocationFix(
  latitude: 31.0409,
  longitude: 31.3785,
  accuracyMeters: 12,
);

void main() {
  group('one press, one read', () {
    test('a point comes back with the name the device gave it', () async {
      final namer = _FakeNamer('المنصورة');
      final reader = PrayerLocationReader(
        service: _FakeService(const LocationFound(_mansoura)),
        namer: namer,
      );

      final attempt = await reader.readOnce();

      expect(attempt, isA<LocationFound>());
      final found = attempt as LocationFound;
      expect(found.fix.latitude, closeTo(31.0409, 1e-9));
      expect(found.cityName, 'المنصورة');
      expect(found.nameKnown, isTrue);
      expect(namer.lastLatitude, closeTo(31.0409, 1e-9));
      expect(namer.lastLongitude, closeTo(31.3785, 1e-9));
    });

    test('a point the platform cannot name is still a point', () async {
      final reader = PrayerLocationReader(
        service: _FakeService(const LocationFound(_mansoura)),
        namer: _FakeNamer(null),
      );

      final found = await reader.readOnce() as LocationFound;

      expect(found.nameKnown, isFalse);
      expect(found.cityName, isNull);
      // The coordinates are what the calculation uses, so they survive.
      expect(found.fix.latitude, closeTo(31.0409, 1e-9));
      expect(found.fix.longitude, closeTo(31.3785, 1e-9));
    });

    test(
      'every refusal keeps its own reason and never invents a point',
      () async {
        for (final reason in LocationFailure.values) {
          final service = _FakeService(
            LocationRefused(reason, detail: 'device said so'),
          );
          final namer = _FakeNamer('القاهرة');
          final reader = PrayerLocationReader(service: service, namer: namer);

          final attempt = await reader.readOnce();

          expect(attempt, isA<LocationRefused>(), reason: '$reason');
          final refused = attempt as LocationRefused;
          expect(refused.reason, reason);
          expect(refused.detail, 'device said so');
          // No name lookup is even attempted without a point.
          expect(namer.lastLatitude, isNull);
          expect(service.reads, 1);
        }
      },
    );

    test('nothing reads the device until the press', () {
      final service = _FakeService(const LocationFound(_mansoura));
      PrayerLocationReader(service: service, namer: _FakeNamer(null));

      expect(service.reads, 0);
    });
  });

  group('what a reading does to the settings', () {
    test('the device point becomes the calculation reference', () {
      final settings = const AppSettings();

      final updated = settingsWithDeviceLocation(
        settings,
        const LocationFound(_mansoura, cityName: 'المنصورة'),
      );

      expect(updated.prayerLatitude, 31.0409);
      expect(updated.prayerLongitude, 31.3785);
      expect(updated.prayerCity, 'المنصورة');
      expect(updated.prayerLocationSource, PrayerLocationSource.device);
      // The calculation method is the user's choice and the reading does not
      // touch it.
      expect(updated.prayerMethodIndex, settings.prayerMethodIndex);
    });

    test('an unnamed point stores no city and keeps the coordinates', () {
      final updated = settingsWithDeviceLocation(
        const AppSettings(),
        const LocationFound(_mansoura),
      );

      expect(updated.prayerCity, isEmpty);
      expect(updated.prayerLatitude, 31.0409);
      expect(updated.prayerLongitude, 31.3785);
      expect(updated.prayerLocationSource, PrayerLocationSource.device);
    });

    test('a manual pick wins over an earlier device reading', () {
      final fromDevice = settingsWithDeviceLocation(
        const AppSettings(),
        const LocationFound(_mansoura, cityName: 'المنصورة'),
      );
      final cairo = PrayerCity.all.firstWhere((city) => city.name == 'القاهرة');

      final updated = settingsWithManualCity(fromDevice, cairo);

      expect(updated.prayerCity, 'القاهرة');
      expect(updated.prayerLatitude, cairo.latitude);
      expect(updated.prayerLongitude, cairo.longitude);
      expect(updated.prayerLocationSource, PrayerLocationSource.manual);
    });
  });

  group('a point and the city it sits in agree', () {
    test('the device point for Al Mansurah gives the city times', () {
      const utcOffset = Duration(hours: 2);
      final fromDevice = settingsWithDeviceLocation(
        const AppSettings(),
        const LocationFound(_mansoura, cityName: 'المنصورة'),
      );
      final city = PrayerCity.all.firstWhere((c) => c.name == 'المنصورة');
      final fromCity = settingsWithManualCity(const AppSettings(), city);
      final date = DateTime(2026, 12, 17);

      final deviceTimes = computePrayerTimes(
        date: date,
        latitude: fromDevice.prayerLatitude,
        longitude: fromDevice.prayerLongitude,
        utcOffset: utcOffset,
      );
      final cityTimes = computePrayerTimes(
        date: date,
        latitude: fromCity.prayerLatitude,
        longitude: fromCity.prayerLongitude,
        utcOffset: utcOffset,
      );

      expect(deviceTimes.fajr, cityTimes.fajr);
      expect(deviceTimes.sunrise, cityTimes.sunrise);
      expect(deviceTimes.dhuhr, cityTimes.dhuhr);
      expect(deviceTimes.asr, cityTimes.asr);
      expect(deviceTimes.maghrib, cityTimes.maghrib);
      expect(deviceTimes.isha, cityTimes.isha);

      final deviceBearing = qiblaBearing(
        latitude: fromDevice.prayerLatitude,
        longitude: fromDevice.prayerLongitude,
      );
      final cityBearing = qiblaBearing(
        latitude: fromCity.prayerLatitude,
        longitude: fromCity.prayerLongitude,
      );
      expect(deviceBearing, cityBearing);
      // 139.8 degrees from Al Mansurah, which the screen writes as 140.
      expect(deviceBearing.round(), 140);
    });

    test('a point a few kilometres away moves nothing on the screen', () {
      final here = computePrayerTimes(
        date: DateTime(2026, 12, 17),
        latitude: 31.0409,
        longitude: 31.3785,
        utcOffset: const Duration(hours: 2),
      );
      // About 4 km north-east: a GPS answer is rarely tighter than this.
      final nearby = computePrayerTimes(
        date: DateTime(2026, 12, 17),
        latitude: 31.0700,
        longitude: 31.4100,
        utcOffset: const Duration(hours: 2),
      );

      expect(
        here.fajr.difference(nearby.fajr).inMinutes.abs(),
        lessThanOrEqualTo(1),
      );
      expect(
        here.maghrib.difference(nearby.maghrib).inMinutes.abs(),
        lessThanOrEqualTo(1),
      );
    });
  });
}
