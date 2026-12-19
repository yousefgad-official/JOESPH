/// Arabic-Indic digits for the Arabic interface.
///
/// The app's own convention for stored and exported numbers stays Latin; this
/// is only how a number is drawn on an Arabic screen, so a balance reads
/// ٤٬٨٥٠ ج.م rather than 4,850 ج.م.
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

  static final RegExp _digit = RegExp(r'[0-9]');

  /// Converts every Latin digit in [input] to its Arabic-Indic form. Anything
  /// that is not a digit is left exactly as it was.
  static String arabic(String input) => input.replaceAllMapped(
    _digit,
    (match) => _arabicDigits[int.parse(match[0]!)],
  );

  static String of(String input, {required bool isArabic}) =>
      isArabic ? arabic(input) : input;

  /// A count, in the right digits.
  static String count(int value, {required bool isArabic}) =>
      of('$value', isArabic: isArabic);
}
