// Arabic changes the noun with the number, and the app counted everything with
// one form: "٣ مهمة" instead of "٣ مهام". These are the rules, not a style.
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/format/plural.dart';

void main() {
  String ar(int n) => Plural.of(
    n,
    isArabic: true,
    one: 'مهمة واحدة',
    two: 'مهمتان',
    few: 'مهام',
    many: 'مهمة',
  );

  test('Arabic picks the form the number asks for', () {
    expect(ar(0), '٠ مهام');
    expect(ar(1), 'مهمة واحدة');
    expect(ar(2), 'مهمتان');
    expect(ar(3), '٣ مهام');
    expect(ar(10), '١٠ مهام');
    expect(ar(11), '١١ مهمة');
    expect(ar(25), '٢٥ مهمة');
    expect(ar(100), '١٠٠ مهمة');
    // The hundreds do not change the form: 103 counts as three again.
    expect(ar(103), '١٠٣ مهام');
    expect(ar(111), '١١١ مهمة');
  });

  test('zero can say something better than a plural', () {
    expect(
      Plural.of(
        0,
        isArabic: true,
        one: 'مهمة واحدة',
        two: 'مهمتان',
        few: 'مهام',
        many: 'مهمة',
        none: 'لا مهام',
      ),
      'لا مهام',
    );
  });

  test('English only needs one and many, and keeps Latin digits', () {
    String en(int n) => Plural.of(
      n,
      isArabic: false,
      one: 'task',
      two: 'tasks',
      few: 'tasks',
      many: 'tasks',
    );
    expect(en(0), '0 tasks');
    expect(en(1), '1 task');
    expect(en(2), '2 tasks');
    expect(en(11), '11 tasks');
  });
}
