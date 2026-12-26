import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The rules that keep the screens looking like one app, checked against the
/// source instead of remembered.
///
/// These are not style opinions: each one is a thing that drifted once and
/// showed up as a screen that did not match its neighbours.
void main() {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      // The PDF renderer draws a printed page with its own point sizes; it is
      // not a screen and its type has nothing to do with the app's scale.
      .where((f) => !f.path.contains('/core/pdf/'))
      .toList();

  /// The type scale in `AppTheme.textTheme`, plus the ten-point caption the
  /// small labels sit on and the one display numeral on the tasbeeh counter.
  final scale = <double>{10, 11, 12, 13, 14, 15, 16, 17, 18, 20, 24, 28, 34, 64};

  test('every font size comes from the one type scale', () {
    final pattern = RegExp(r'fontSize: ([0-9]+(?:\.[0-9]+)?)');
    final bad = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync();
      for (final match in pattern.allMatches(source)) {
        final value = double.parse(match.group(1)!);
        if (!scale.contains(value)) {
          final line = source.substring(0, match.start).split('\n').length;
          bad.add('${file.path}:$line → $value');
        }
      }
    }
    expect(bad, isEmpty, reason: 'sizes outside the scale: ${bad.join(', ')}');
  });

  test('nothing is laid out to a fixed left or right side', () {
    final fixed = RegExp(
      r'EdgeInsets\.only\([^)]*\b(?:left|right):'
      r'|Alignment\.center(?:Left|Right)',
    );
    // A four-sided inset is only a problem when its two horizontal values
    // differ: equal values read the same in both directions.
    final ltrb = RegExp(r'EdgeInsets\.fromLTRB\(\s*([^,]+),\s*([^,]+),\s*([^,]+),');
    final bad = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync();
      for (final match in fixed.allMatches(source)) {
        final line = source.substring(0, match.start).split('\n').length;
        bad.add('${file.path}:$line → ${match.group(0)}');
      }
      for (final match in ltrb.allMatches(source)) {
        final left = match.group(1)!.trim();
        final right = match.group(3)!.trim();
        if (left != right) {
          final line = source.substring(0, match.start).split('\n').length;
          bad.add('${file.path}:$line → fromLTRB($left …, $right …)');
        }
      }
    }
    expect(
      bad,
      isEmpty,
      reason: 'fixed sides break in Arabic: ${bad.join(', ')}',
    );
  });

  test('every screen with a Scaffold owns its insets', () {
    // The shell is the one Scaffold that must not wrap its body: the pages it
    // hosts carry their own insets, and its bars are SafeAreas of their own.
    const shells = <String>{'lib/features/shell/app_shell.dart'};
    final bad = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync();
      if (!source.contains('Scaffold(')) continue;
      if (shells.contains(file.path)) continue;
      if (source.contains('SafeArea') || source.contains('PageScaffold')) {
        continue;
      }
      bad.add(file.path);
    }
    expect(
      bad,
      isEmpty,
      reason:
          'a page without SafeArea or PageScaffold draws under the status bar: '
          '${bad.join(', ')}',
    );
  });

  test('no file carries an unfinished note', () {
    final pattern = RegExp(r'\b(TODO|FIXME|XXX)\b');
    final bad = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync();
      for (final match in pattern.allMatches(source)) {
        final line = source.substring(0, match.start).split('\n').length;
        bad.add('${file.path}:$line');
      }
    }
    expect(bad, isEmpty, reason: 'unfinished work left behind: ${bad.join(', ')}');
  });
}
