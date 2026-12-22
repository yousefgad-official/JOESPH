/// How a number is drawn, in one place.
///
/// The app's rule, decided by the owner on 22 December 2026: **digits on every
/// screen are Latin (0-9)**, in both languages and on every surface — prayer
/// times, counters, dates, large amounts. The Arabic-Indic forms are still
/// *accepted* where a user types them (see `Money.tryParse`), because a phone
/// keyboard on an Arabic layout can produce them; they are never drawn.
///
/// [of] therefore normalises to Latin instead of converting to Arabic-Indic.
/// It keeps its `isArabic` parameter because every call site passes it and the
/// decision it once carried may be revisited; the parameter no longer changes
/// the digits.
class Numerals {
  const Numerals._();

  static const List<String> _arabicDigits = [
    '٠',
    '١',
    '٢',
    '٣',
    '٤',
    '٥',
    '٦',
    '٧',
    '٨',
    '٩',
  ];

  static const String _latinDigits = '0123456789';
  static const String _extendedArabicDigits = '۰۱۲۳۴۵۶۷۸۹';

  static final RegExp _digit = RegExp(r'[0-9]');
  static final RegExp _anyArabicDigit = RegExp('[\u0660-\u0669\u06F0-\u06F9]');

  /// Converts every Latin digit in [input] to its Arabic-Indic form. Kept for
  /// the rare surface that wants the book's own spelling; nothing in the
  /// interface uses it now.
  static String arabic(String input) => input.replaceAllMapped(
    _digit,
    (match) => _arabicDigits[int.parse(match[0]!)],
  );

  /// Converts every Arabic-Indic or extended Arabic-Indic digit in [input] to
  /// its Latin form. Anything that is not a digit is left exactly as it was.
  static String latin(String input) {
    if (!_anyArabicDigit.hasMatch(input)) return input;
    return input.replaceAllMapped(_anyArabicDigit, (match) {
      final char = match[0]!;
      final index = _arabicDigits.indexOf(char);
      if (index >= 0) return _latinDigits[index];
      return _latinDigits[_extendedArabicDigits.indexOf(char)];
    });
  }

  /// A string as it is drawn: Latin digits, whatever it came in as.
  static String of(String input, {required bool isArabic}) => latin(input);

  /// A count, in the right digits.
  static String count(int value, {required bool isArabic}) =>
      of('$value', isArabic: isArabic);
}
