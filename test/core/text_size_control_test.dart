import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/features/settings/text_size_control.dart';

/// The slider, its label and the stored value are one number. The app's default
/// is 100%, so 100% has to be a stop the slider can show and land on.
void main() {
  test('100% is a stop on the slider', () {
    expect(TextSizeControl.snap(1.0), 1.0);
    expect(
      TextSizeControl.percentLabel(TextSizeControl.snap(1.0), isArabic: false),
      '100%',
    );
    // In Arabic the number is Arabic-Indic: the digit guard found a Latin
    // 100% sitting beside Arabic copy on the settings screen.
    expect(
      TextSizeControl.percentLabel(TextSizeControl.snap(1.0), isArabic: true),
      '١٠٠%',
    );
  });

  test('every stop is a whole percentage the label can print', () {
    final stops = <double>{};
    for (var i = 0; i <= TextSizeControl.steps; i++) {
      final raw =
          TextSizeControl.min +
          (TextSizeControl.max - TextSizeControl.min) * i / TextSizeControl.steps;
      stops.add(TextSizeControl.snap(raw));
    }
    expect(stops, contains(1.0));
    for (final stop in stops) {
      final label = TextSizeControl.percentLabel(stop, isArabic: false);
      expect(label, endsWith('%'));
      expect(int.parse(label.replaceAll('%', '')), (stop * 100).round());
    }
  });

  test('a raw value snaps to the nearest stop, not past it', () {
    expect(TextSizeControl.snap(0.99), 1.0);
    expect(TextSizeControl.snap(0.86), 0.85);
    expect(TextSizeControl.snap(1.44), 1.45);
  });
}
