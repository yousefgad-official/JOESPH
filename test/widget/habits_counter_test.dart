import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The habit card prints a count out of 28, and it used to print "4 / 28" with
/// the slash floating between two spaces: the label is a count, not a fraction
/// split in two. The label lives inside a card that needs a whole database to
/// build, so the guard is on the source of that one string.
void main() {
  test('the four-week count has no space around its slash', () {
    final source = File('lib/features/tasks/habits_tab.dart').readAsStringSync();
    // The count and its 28 are two counted numbers now, so the slash is what
    // the two pieces share: the closing quote of the first meets the slash of
    // the second with nothing between them.
    // The two counted numbers meet at the slash: the first string ends, the
    // second begins with the slash, and nothing sits between them but the
    // quote marks and the line break.
    expect(
      source,
      matches(
        RegExp(
          r"\$\{Numerals\.count\(summary\.keptDays[^)]*\)\}'\s*"
          r"'/\$\{Numerals\.count\(28",
        ),
      ),
      reason: 'the count reads 4/28, not 4 / 28',
    );
  });
}
