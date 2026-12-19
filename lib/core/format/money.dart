import 'package:intl/intl.dart';

/// Money is stored as integer minor units (piastres) so that no rounding error
/// can ever creep into a balance. Formatting is the only place a decimal
/// appears.
class Money implements Comparable<Money> {
  const Money(this.minor, this.currency);

  final int minor;
  final String currency;

  static const String defaultCurrency = 'EGP';

  /// The amount as a decimal string with two places, built from the integer
  /// minor units: a spreadsheet cell gets 1275.50, and the split is done on the
  /// integer so no binary rounding can turn 1.005 into 1.00.
  String get amountText {
    final abs = minor.abs();
    final whole = abs ~/ 100;
    final cents = (abs % 100).toString().padLeft(2, '0');
    return '${minor < 0 ? '-' : ''}$whole.$cents';
  }

  /// The amount as a number, for a spreadsheet cell. Built from [amountText] so
  /// the value is the one the user was shown, not a division by 100.
  double get amount => double.parse(amountText);

  static const Map<String, String> currencySymbols = {
    'EGP': 'ج.م',
    'USD': r'$',
    'EUR': '€',
    'GBP': '£',
    'SAR': 'ر.س',
    'AED': 'د.إ',
  };

  /// Every currency here has two decimal places, because the whole app shows
  /// and parses two. A three-decimal currency (KWD, BHD, OMR) would be shown
  /// short: 1.250 KWD would read 1.25. Adding one means giving it its own
  /// decimals in formatting, parsing, export and the entry field first.
  static const List<String> supportedCurrencies = [
    'EGP',
    'USD',
    'EUR',
    'GBP',
    'SAR',
    'AED',
  ];

  static Money zero(String currency) => Money(0, currency);

  bool get isZero => minor == 0;
  bool get isNegative => minor < 0;
  double get asDouble => minor / 100.0;

  Money operator +(Money other) {
    _assertSameCurrency(other);
    return Money(minor + other.minor, currency);
  }

  Money operator -(Money other) {
    _assertSameCurrency(other);
    return Money(minor - other.minor, currency);
  }

  Money operator -() => Money(-minor, currency);

  bool get isPositive => minor > 0;

  void _assertSameCurrency(Money other) {
    if (other.currency != currency) {
      throw ArgumentError(
        'Cannot combine $currency with ${other.currency}; convert first.',
      );
    }
  }

  String symbol() => currencySymbols[currency] ?? currency;

  /// Formats with Latin digits, two decimals and the currency symbol, for
  /// example "12,750.00 ج.م".
  /// The currency as it is written in [languageCode]: the Arabic symbol for
  /// Arabic, the ISO code for anything else, so an English screen never shows
  /// an Arabic word for the pound.
  String symbolFor(String languageCode) =>
      languageCode.startsWith('ar') ? symbol() : currency;

  String format({
    bool withSymbol = true,
    bool signed = false,
    String languageCode = 'ar',
  }) {
    final formatter = NumberFormat.decimalPatternDigits(
      locale: 'en',
      decimalDigits: 2,
    );
    final digits = formatter.format(asDouble.abs());
    final prefix = minor < 0 ? '-' : (signed && minor > 0 ? '+' : '');
    final body = '$prefix$digits';
    return withSymbol ? '$body ${symbolFor(languageCode)}' : body;
  }

  /// Parses user input, accepting Arabic-Indic digits, spaces, thousands
  /// separators and the currency symbol. Returns null when the input is not a
  /// number.
  ///
  /// The digits are read as integers, never as a double: `1.005 * 100` is
  /// 100.49999999999999 in binary floating point, which would store one piastre
  /// less than the user typed. A third decimal rounds away from zero.
  static Money? tryParse(String input, String currency) {
    var text = input.trim();
    if (text.isEmpty) return null;
    text = _toLatinDigits(text);
    // Arabic decimal separator becomes a dot; thousands separators (Arabic and
    // Latin) are dropped.
    text = text.replaceAll('\u066B', '.');
    text = text.replaceAll(RegExp('[\u066C,\u00A0\u202F ]'), '');
    text = text.replaceAll(RegExp(r'[^\d.\-+]'), '');
    final negative = text.startsWith('-');
    final body = text.replaceFirst(RegExp(r'^[+-]'), '');
    if (body.isEmpty) return null;
    final parts = body.split('.');
    if (parts.length > 2) return null;
    final wholeText = parts.first.isEmpty ? '0' : parts.first;
    final fraction = parts.length == 2 ? parts[1] : '';
    final whole = int.tryParse(wholeText);
    if (whole == null) return null;
    var piastres = 0;
    if (fraction.isNotEmpty) {
      final two = fraction.padRight(2, '0').substring(0, 2);
      piastres = int.tryParse(two) ?? -1;
      if (piastres < 0) return null;
      if (fraction.length > 2 && int.parse(fraction[2]) >= 5) piastres += 1;
    }
    final minor = whole * 100 + piastres;
    return Money(negative ? -minor : minor, currency);
  }

  static String _toLatinDigits(String input) {
    const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
    const extended = '۰۱۲۳۴۵۶۷۸۹';
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final char = String.fromCharCode(rune);
      final arabicIndex = arabicIndic.indexOf(char);
      if (arabicIndex >= 0) {
        buffer.write(arabicIndex);
        continue;
      }
      final extendedIndex = extended.indexOf(char);
      if (extendedIndex >= 0) {
        buffer.write(extendedIndex);
        continue;
      }
      buffer.write(char);
    }
    return buffer.toString();
  }

  @override
  int compareTo(Money other) => minor.compareTo(other.minor);

  @override
  bool operator ==(Object other) =>
      other is Money && other.minor == minor && other.currency == currency;

  @override
  int get hashCode => Object.hash(minor, currency);

  @override
  String toString() => 'Money($minor $currency)';
}
