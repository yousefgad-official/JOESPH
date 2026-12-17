import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/brand/brand.dart';

void main() {
  test('the About version is the version in pubspec', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(
      r'^version:\s*([0-9.]+)\+([0-9]+)\s*$',
      multiLine: true,
    ).firstMatch(pubspec);
    expect(match, isNotNull, reason: 'pubspec has no version line');
    expect(match!.group(1), Brand.appVersion);
    expect(int.parse(match.group(2)!), Brand.buildNumber);
  });
}
