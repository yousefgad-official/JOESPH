import 'numerals.dart';

/// A count with the noun in the form Arabic asks for.
///
/// Arabic changes the noun with the number: one task, two tasks, three to ten
/// tasks, eleven tasks. Writing "٣ مهمة" reads as broken to anyone who speaks
/// it, and the app did exactly that everywhere it counted anything.
///
/// One function, one place, five arguments: the number and the four forms.
/// Screens pass their own words; nothing here knows what is being counted.
class Plural {
  const Plural._();

  /// [one] is used for 1, [two] for 2, [few] for 3-10 and [many] for 11 and
  /// above (and for 0, where Arabic uses the plural). [none] overrides 0 when
  /// the screen has something better to say than "no tasks".
  static String of(
    int count, {
    required bool isArabic,
    required String one,
    required String two,
    required String few,
    required String many,
    String? none,
  }) {
    final n = count.abs();
    final digits = Numerals.count(count, isArabic: isArabic);
    if (!isArabic) {
      return '$digits ${n == 1 ? one : few}';
    }
    // A phrase written for zero already says it: "لا مهام" does not want a
    // ٠ in front of it.
    if (n == 0) return none ?? '$digits $few';
    if (n == 1) return one;
    if (n == 2) return two;
    // 3-10 take the plural; 11 and up go back to the singular accusative. The
    // hundreds do not matter: 103 is "three" again.
    final remainder = n % 100;
    final noun = (remainder >= 3 && remainder <= 10) ? few : many;
    return '$digits $noun';
  }
}
