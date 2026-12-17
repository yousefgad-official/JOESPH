import 'package:local_auth/local_auth.dart';

/// The device's own fingerprint or face check.
///
/// The PIN stays the fallback: this only ever answers "yes, it is the owner",
/// and the gate keeps working when there is no sensor, when it is not
/// enrolled, or when the attempt fails.
class Biometric {
  const Biometric._();

  static final LocalAuthentication _auth = LocalAuthentication();

  static Future<bool> isAvailable() async {
    try {
      final supported = await _auth.isDeviceSupported();
      final enrolled = await _auth.canCheckBiometrics;
      return supported && enrolled;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }
}
