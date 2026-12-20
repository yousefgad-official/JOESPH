import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/export/csv.dart';

void main() {
  group('csvCell', () {
    test('quotes CSV delimiters, quotes and line breaks', () {
      expect(csvCell('shop, east'), '"shop, east"');
      expect(csvCell('said "yes"'), '"said ""yes"""');
      expect(csvCell('line one\nline two'), '"line one\nline two"');
    });

    test(
      'prefixes spreadsheet formulas, including whitespace-prefixed ones',
      () {
        expect(csvCell('=1+1'), "'=1+1");
        expect(csvCell('+1+1'), "'+1+1");
        expect(csvCell('  @SUM(A1:A2)'), "'  @SUM(A1:A2)");
        expect(csvCell('\t-2+3'), "'\t-2+3");
      },
    );

    test('leaves ordinary text and numeric values unchanged', () {
      expect(csvCell('Groceries'), 'Groceries');
      expect(csvCell('1250.00'), '1250.00');
      expect(csvCell('EGP'), 'EGP');
    });
  });
}
