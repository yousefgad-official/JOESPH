import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/format/money.dart';

void main() {
  group('Money formatting', () {
    test('formats with two decimals and the currency symbol', () {
      expect(const Money(1275000, 'EGP').format(), '12,750.00 ج.م');
    });

    test('formats zero', () {
      expect(const Money(0, 'EGP').format(), '0.00 ج.م');
    });

    test('keeps the sign and can show an explicit plus', () {
      expect(const Money(-4550, 'EGP').format(), '-45.50 ج.م');
      expect(const Money(4550, 'EGP').format(signed: true), '+45.50 ج.م');
    });

    test('can format without the symbol', () {
      expect(const Money(123456, 'USD').format(withSymbol: false), '1,234.56');
    });
  });

  group('Money parsing', () {
    test('parses plain decimals', () {
      expect(Money.tryParse('150.50', 'EGP')!.minor, 15050);
    });

    test('parses Arabic-Indic digits', () {
      expect(Money.tryParse('١٥٠٫٥٠', 'EGP')!.minor, 15050);
    });

    test('ignores thousands separators and spaces', () {
      expect(Money.tryParse(' 1,250.75 ', 'EGP')!.minor, 125075);
    });

    test('rounds to the nearest piastre', () {
      expect(Money.tryParse('10.005', 'EGP')!.minor, 1001);
    });

    test('rounds a third decimal without floating point drift', () {
      // Every one of these is a case where 1.005 * 100 in binary floating point
      // lands just under the half, and the old parser stored a piastre short.
      expect(Money.tryParse('1.005', 'EGP')!.minor, 101);
      expect(Money.tryParse('8.165', 'EGP')!.minor, 817);
      expect(Money.tryParse('0.145', 'EGP')!.minor, 15);
      expect(Money.tryParse('1.999', 'EGP')!.minor, 200);
      expect(Money.tryParse('0.004', 'EGP')!.minor, 0);
    });

    test('reads a long amount exactly', () {
      expect(Money.tryParse('12345678901.23', 'EGP')!.minor, 1234567890123);
    });

    test('keeps the sign of a negative amount', () {
      expect(Money.tryParse('-45.50', 'EGP')!.minor, -4550);
      expect(Money.tryParse('+45.50', 'EGP')!.minor, 4550);
    });

    test('rejects two decimal points', () {
      expect(Money.tryParse('1.2.3', 'EGP'), isNull);
    });

    test('rejects nonsense', () {
      expect(Money.tryParse('abc', 'EGP'), isNull);
      expect(Money.tryParse('', 'EGP'), isNull);
      expect(Money.tryParse('-', 'EGP'), isNull);
    });
  });

  group('Money arithmetic', () {
    test('adds and subtracts exactly', () {
      const a = Money(1010, 'EGP');
      const b = Money(2005, 'EGP');
      expect((a + b).minor, 3015);
      expect((b - a).minor, 995);
    });

    test('refuses to mix currencies', () {
      expect(
        () => const Money(100, 'EGP') + const Money(100, 'USD'),
        throwsArgumentError,
      );
    });

    test('equality is by amount and currency', () {
      expect(const Money(100, 'EGP'), const Money(100, 'EGP'));
      expect(const Money(100, 'EGP'), isNot(const Money(100, 'USD')));
    });
  });
}
