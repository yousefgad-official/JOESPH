import 'dart:async';

import 'package:geocoding/geocoding.dart' as geocoding;
import 'package:geolocator/geolocator.dart';

/// Why a press of "use my location" produced no point.
///
/// The screen says which one it was, because the three need different things
/// from the user: a fresh answer, the app settings, or the device settings.
enum LocationFailure {
  /// The user said no, but the system will still ask. Pressing again is a real
  /// option.
  denied,

  /// The user said no and the system will not ask again. Only the app settings
  /// can turn it back on, so the screen offers that instead of asking forever.
  deniedForever,

  /// Location is switched off for the whole device, so no app can read it.
  servicesDisabled,

  /// The read started and produced nothing: no fix in time, or the platform
  /// refused it. [LocationRefused.detail] carries what the platform said.
  readFailed,

  /// The permission was asked for and the device never answered: the dialog was
  /// left open, or the app was put in the background while it was up. Waiting
  /// for that answer for ever leaves the screen reading with no way out, which
  /// is worse than saying so and offering the settings.
  noAnswer,
}

/// A point read once from the device.
class LocationFix {
  const LocationFix({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
  });

  final double latitude;
  final double longitude;

  /// How wide the platform said its own answer was, in metres. Null when it
  /// did not say.
  final double? accuracyMeters;
}

/// What one read of the device position ended in.
sealed class LocationAttempt {
  const LocationAttempt();
}

/// The device answered with a point.
class LocationFound extends LocationAttempt {
  const LocationFound(this.fix, {this.cityName});

  final LocationFix fix;

  /// The place name the platform returned, or null when it could not name the
  /// point. A missing name is not a failure: the coordinates are what the
  /// calculation uses, and the screen says the name is unknown.
  final String? cityName;

  bool get nameKnown => cityName != null && cityName!.trim().isNotEmpty;

}

/// No point, and the reason why.
class LocationRefused extends LocationAttempt {
  const LocationRefused(this.reason, {this.detail});

  final LocationFailure reason;

  /// The platform's own words when there are any, kept for the report rather
  /// than shown raw to the user.
  final String? detail;
}

/// Reads the device position. One press, one read: nothing here keeps
/// listening, so the battery is untouched between presses.
abstract class LocationService {
  Future<LocationAttempt> readOnce();

  /// The app's own settings page, where a permanently refused permission is
  /// turned back on.
  Future<void> openAppSettings();

  /// The device's location switch.
  Future<void> openLocationSettings();
}

/// The real device, through the platform's own location service.
///
/// The permission is asked for at the moment of the press and never before, and
/// only while the app is in use: there is no background location anywhere in
/// this app, and the manifest says so.
class DeviceLocationService implements LocationService {
  const DeviceLocationService();

  @override
  Future<LocationAttempt> readOnce() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationRefused(LocationFailure.servicesDisabled);
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        // The answer comes from a person looking at a dialog. If it never
        // comes, the screen has to stop saying it is reading and say that
        // instead: an unanswered request is not a refusal, so it gets its own
        // reason and its own line.
        var answered = true;
        permission = await Geolocator.requestPermission().timeout(
          const Duration(seconds: 15),
          onTimeout: () {
            answered = false;
            return LocationPermission.denied;
          },
        );
        // A refusal is an answer and keeps its own line; only silence is this.
        if (!answered) {
          return const LocationRefused(LocationFailure.noAnswer);
        }
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationRefused(LocationFailure.deniedForever);
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return const LocationRefused(LocationFailure.denied);
      }

      // One fix, not a stream: the screen needs a point, not a track. High
      // accuracy asks for the precise provider, which is what the Qibla
      // direction is drawn from. The platform's own time limit is not always
      // enforced, so the wait is capped here as well.
      final position =
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 25),
            ),
          ).timeout(
            const Duration(seconds: 35),
            onTimeout: () => throw TimeoutException('no fix from the device'),
          );
      return LocationFound(
        LocationFix(
          latitude: position.latitude,
          longitude: position.longitude,
          accuracyMeters: position.accuracy,
        ),
      );
    } on TimeoutException {
      return const LocationRefused(
        LocationFailure.readFailed,
        detail: 'no fix within the time limit',
      );
    } catch (error) {
      return LocationRefused(LocationFailure.readFailed, detail: '$error');
    }
  }

  @override
  Future<void> openAppSettings() => Geolocator.openAppSettings();

  @override
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();
}

/// Turns a point into a place name.
abstract class PlaceNamer {
  /// The city the point sits in, or null when the platform cannot name it.
  Future<String?> cityNameFor(double latitude, double longitude);
}

/// The platform's own reverse geocoder.
///
/// The lookup is best effort on purpose: it needs a network the app otherwise
/// does not, so when it fails the coordinates still drive the calculation and
/// the screen says the name is unknown instead of inventing one.
class DevicePlaceNamer implements PlaceNamer {
  const DevicePlaceNamer();

  @override
  Future<String?> cityNameFor(double latitude, double longitude) async {
    try {
      // The platform geocoder can sit on a request for minutes when it has no
      // network answer. A name is a convenience, so it gets a short leash and
      // the coordinates go ahead without it.
      final marks = await geocoding.Geocoding()
          .placemarkFromCoordinates(latitude, longitude)
          .timeout(const Duration(seconds: 8));
      for (final mark in marks) {
        for (final candidate in <String?>[
          mark.locality,
          mark.subAdministrativeArea,
          mark.administrativeArea,
          mark.subLocality,
        ]) {
          final name = candidate?.trim() ?? '';
          if (name.isNotEmpty) return name;
        }
      }
    } catch (_) {
      // No name from the device. The coordinates are still the answer.
      return null;
    }
    return null;
  }
}
