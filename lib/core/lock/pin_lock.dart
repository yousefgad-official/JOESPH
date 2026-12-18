import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

/// The app lock: a PIN the user sets, stored only as a salted PBKDF2 hash.
///
/// The PIN itself is never written anywhere, so a lost PIN means the lock is
/// removed by wiping the app's data, not recovered.
class PinLock {
  const PinLock({required this.hash, required this.salt});

  final String hash;
  final String salt;

  static const iterations = 60000;

  static String newSalt({Random? random}) {
    final rng = random ?? Random.secure();
    final bytes = Uint8List.fromList(
      List<int>.generate(16, (_) => rng.nextInt(256)),
    );
    return base64Url.encode(bytes);
  }

  static String derive(String pin, String salt) {
    final derivator = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
      ..init(Pbkdf2Parameters(base64Url.decode(salt), iterations, 32));
    final key = derivator.process(Uint8List.fromList(utf8.encode(pin)));
    return base64Url.encode(key);
  }

  static PinLock create(String pin, {Random? random}) {
    final salt = newSalt(random: random);
    return PinLock(hash: derive(pin, salt), salt: salt);
  }

  bool matches(String pin) => constantTimeEquals(derive(pin, salt), hash);

  /// The pad and the setter read the same two numbers. A PIN longer than
  /// [maxLength] could never be typed in full, which would lock the user out of
  /// their own data: the only way back is wiping the app.
  static const int minLength = 4;
  static const int maxLength = 8;

  /// A PIN has to be four to eight digits: shorter is a lock that only looks
  /// like one, longer cannot be entered.
  static bool isAcceptable(String pin) =>
      pin.length >= minLength &&
      pin.length <= maxLength &&
      RegExp(r'^\d+$').hasMatch(pin);
}

/// Compares two secrets without stopping at the first different character, so
/// the time a comparison takes says nothing about how much of it was right.
bool constantTimeEquals(String a, String b) {
  if (a.length != b.length) return false;
  var difference = 0;
  for (var i = 0; i < a.length; i++) {
    difference |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return difference == 0;
}
