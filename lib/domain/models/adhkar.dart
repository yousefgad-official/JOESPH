/// One dhikr: the text itself, how many times it is said, and where it comes
/// from. Nothing here is generated or paraphrased: the collection is a starter
/// set that still has to be reviewed by a qualified editor before release, which
/// the screen says out loud.
class Dhikr {
  const Dhikr({
    required this.id,
    required this.text,
    required this.repeat,
    required this.source,
    this.grade = '',
    this.grader = '',
  });

  final String id;
  final String text;
  final int repeat;

  /// Collection the text is reported from, for example "رواه مسلم".
  final String source;

  /// The grade of the report: صحيح or حسن. Empty for the book's adhkar, which
  /// carry a takhrij instead, and for Quranic text.
  final String grade;

  /// Who graded it, for example "صححه الألباني في صحيح الجامع".
  final String grader;
}

/// A group of adhkar read at one time of day, or on one occasion.
class AdhkarGroup {
  const AdhkarGroup({
    required this.id,
    required this.titleKey,
    required this.items,
  });

  final String id;
  final String titleKey;
  final List<Dhikr> items;
}
