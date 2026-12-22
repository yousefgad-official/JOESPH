// Arabic changes the noun with the number, and the app counted everything with
// one form: "3 مهمة" instead of "3 مهام". These are the rules, not a style.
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
    expect(ar(0), '0 مهام');
    expect(ar(1), 'مهمة واحدة');
    expect(ar(2), 'مهمتان');
    expect(ar(3), '3 مهام');
    expect(ar(10), '10 مهام');
    expect(ar(11), '11 مهمة');
    expect(ar(25), '25 مهمة');
    expect(ar(100), '100 مهمة');
    // The hundreds do not change the form: 103 counts as three again.
    expect(ar(103), '103 مهام');
    expect(ar(111), '111 مهمة');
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
