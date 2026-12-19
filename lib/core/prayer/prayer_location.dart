import '../../domain/models/app_settings.dart';
import '../location/device_location.dart';
import 'prayer_cities.dart';

/// One press of "use my location", end to end: the point and the name, or the
/// reason there is neither.
///
/// The platform work sits behind [LocationService] and [PlaceNamer] so the whole
/// decision, including what the screen says, is testable without a device.
class PrayerLocationReader {
  const PrayerLocationReader({required this.service, required this.namer});

  final LocationService service;
  final PlaceNamer namer;

  Future<LocationAttempt> readOnce() async {
    final attempt = await service.readOnce();
    if (attempt is! LocationFound) return attempt;
    // A name is a convenience. A failed lookup never loses the point.
    final name = await namer.cityNameFor(
      attempt.fix.latitude,
      attempt.fix.longitude,
    );
    return LocationFound(attempt.fix, cityName: name);
  }
}

/// The settings after the device answered.
///
/// The point becomes the reference the times and the Qibla are worked out from,
/// the name is stored when the device could name it, and the choice is recorded
/// as the device's own so the screen can say where the numbers came from.
AppSettings settingsWithDeviceLocation(
  AppSettings settings,
  LocationFound found,
) {
  return settings.copyWith(
    prayerCity: found.nameKnown ? found.cityName!.trim() : '',
    prayerLatitude: found.fix.latitude,
    prayerLongitude: found.fix.longitude,
    prayerLocationSource: PrayerLocationSource.device,
  );
}

/// The settings after the user picked a city by hand.
///
/// A manual pick always wins over an earlier device reading, and it is recorded
/// as manual so nothing later treats it as a position the device supplied.
AppSettings settingsWithManualCity(AppSettings settings, PrayerCity city) {
  return settings.copyWith(
    prayerCity: city.name,
    prayerLatitude: city.latitude,
    prayerLongitude: city.longitude,
    prayerLocationSource: PrayerLocationSource.manual,
  );
}
