import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/lock/pin_lock.dart';

void main() {
  test('the right PIN matches and a wrong one does not', () {
    final lock = PinLock.create('1234', random: Random(7));
    expect(lock.matches('1234'), isTrue);
    expect(lock.matches('1235'), isFalse);
    expect(lock.matches(''), isFalse);
  });

  test('the PIN itself is not stored', () {
    final lock = PinLock.create('9876', random: Random(3));
    expect(lock.hash.contains('9876'), isFalse);
    expect(lock.salt.contains('9876'), isFalse);
  });

  test('two locks of the same PIN differ, because the salt differs', () {
    final a = PinLock.create('4321');
    final b = PinLock.create('4321');
    expect(a.salt, isNot(b.salt));
    expect(a.hash, isNot(b.hash));
    expect(a.matches('4321'), isTrue);
    expect(b.matches('4321'), isTrue);
  });

  test('a PIN has to be digits, four to eight long', () {
    expect(PinLock.isAcceptable('1234'), isTrue);
    expect(PinLock.isAcceptable('12345678'), isTrue);
    expect(PinLock.isAcceptable('123'), isFalse);
    expect(PinLock.isAcceptable('12a4'), isFalse);
    // Nine digits could never be typed on the pad, which caps at maxLength:
    // accepting one would lock the user out of their own data for good.
    expect(PinLock.isAcceptable('123456789'), isFalse);
  });

  test('the pad cap and the setter agree', () {
    expect(PinLock.isAcceptable('1' * PinLock.maxLength), isTrue);
    expect(PinLock.isAcceptable('1' * (PinLock.maxLength + 1)), isFalse);
    expect(PinLock.isAcceptable('1' * (PinLock.minLength - 1)), isFalse);
  });
}
