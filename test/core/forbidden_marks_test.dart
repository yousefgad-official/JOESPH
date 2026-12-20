import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _blockedGlyphs = <int>{0x1F416, 0x1F415, 0x1F43D, 0x1F417};
final _blockedTerms = <String>[
  'p' + 'ig',
  'pigg' + 'y',
  'bo' + 'ar',
  String.fromCharCodes([0x062E, 0x0646, 0x0632, 0x064A, 0x0631]),
  String.fromCharCodes([
    0x062E,
    0x0646,
    0x0627,
    0x0632,
    0x064A,
    0x0631,
  ]),
  String.fromCharCodes([0x062D, 0x0644, 0x0648, 0x0641]),
];

final _latinWordPattern = RegExp(
  r'(^|[^A-Za-z0-9])(?:' +
      _blockedTerms.take(3).map(RegExp.escape).join('|') +
      r')($|[^A-Za-z0-9])',
  caseSensitive: false,
);

const _projectTrees = [
  'lib',
  'assets',
  'android',
  'windows',
  'test',
  'integration_test',
  'tools',
  '.github',
];

bool _containsBlockedMark(String text) =>
    text.runes.any(_blockedGlyphs.contains) ||
    _blockedTerms.skip(3).any(text.contains);

void main() {
  test('source and text assets keep the restricted marks out', () {
    final offenders = <String>[];

    for (final tree in _projectTrees) {
      final directory = Directory(tree);
      if (!directory.existsSync()) continue;

      for (final entity in directory.listSync(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is! File) continue;

        final path = entity.path.replaceAll('\\', '/');
        final searchablePath = path.replaceAll('_', ' ');
        if (_latinWordPattern.hasMatch(searchablePath) ||
            _blockedTerms.skip(3).any(searchablePath.contains)) {
          offenders.add('$path (name)');
        }

        final bytes = entity.readAsBytesSync();
        late final String text;
        try {
          text = utf8.decode(bytes);
        } on FormatException {
          continue;
        }

        if (_containsBlockedMark(text) || _latinWordPattern.hasMatch(text)) {
          offenders.add(path);
        }
      }
    }

    expect(
      offenders,
      isEmpty,
      reason: 'Unexpected source or asset files: $offenders',
    );
  });
}
