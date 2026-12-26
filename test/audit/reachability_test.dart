// Every file in lib/ has to be reachable from main.dart.
//
// The worst defect in this app was a screen that was written, tested and
// never opened: the finance screen could make an account and never remove
// one, because the delete lived in a file nothing imported. Import-graph
// reachability is what catches that class, and it is cheaper than any review.
//
// A file that is deliberately not reachable belongs in [_allowed], with the
// reason written next to it. The list is meant to shrink.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Files that are allowed to be unreachable, each with the reason.
///
/// Adding a line here is a decision, not a formality: it says the file is
/// either dead and waiting for deletion, or alive only for tests.
const _allowed = <String, String>{
  'lib/features/finance/accounts_tab.dart':
      'Delete and archive moved into the account editor, so nothing imports '
      'this any more. It stays until the reviewer clicks the new buttons '
      'on a device; then it is deleted in the same commit that removes it '
      'from this list.',
  'lib/data/repositories/memory_book_repository.dart':
      'A book repository the tests drive directly; the app reads the shipped '
      'JSON. Used by test/audit/audit_test.dart and test/shots/shot_test.dart.',
};

Set<String> _importsOf(String path) {
  final source = File(path).readAsStringSync();
  // `part` counts: a generated .g.dart is part of the file that names it, and
  // leaving it out reports every build_runner output as an orphan.
  final pattern = RegExp(
    r"^\s*(?:import|export|part)\s+'([^']+)'",
    multiLine: true,
  );
  final targets = <String>{};
  for (final match in pattern.allMatches(source)) {
    var target = match.group(1)!;
    if (target.startsWith('package:joesph/')) {
      target = 'lib/${target.substring('package:joesph/'.length)}';
    } else if (target.startsWith('package:') || target.startsWith('dart:')) {
      continue;
    } else {
      // Every remaining import is a relative path; some are written without
      // the leading './' ('app/app.dart'), so the dot cannot be the test.
      // String dirname, not File.parent: for 'lib/main.dart' the latter is
      // '.', which drops the lib/ prefix and makes every import look foreign.
      final dir = path.substring(0, path.lastIndexOf('/'));
      target = _normalize('$dir/$target');
    }
    targets.add(target);
  }
  return targets;
}

String _normalize(String path) {
  final parts = <String>[];
  for (final segment in path.split('/')) {
    if (segment.isEmpty || segment == '.') continue;
    if (segment == '..') {
      if (parts.isNotEmpty) parts.removeLast();
      continue;
    }
    parts.add(segment);
  }
  return parts.join('/');
}

void main() {
  test('every file in lib is reachable from main.dart', () {
    // Paths from listSync are absolute; everything here is relative to the
    // package root, so the two sets can be compared at all.
    final root = '${Directory.current.path}/';
    final all = <String>{
      for (final entity in Directory('lib').listSync(recursive: true))
        if (entity is File && entity.path.endsWith('.dart'))
          _normalize(entity.path.replaceFirst(root, '')),
    };

    final reachable = <String>{};
    final queue = <String>['lib/main.dart'];
    while (queue.isNotEmpty) {
      final current = queue.removeLast();
      if (!reachable.add(current)) continue;
      if (!all.contains(current)) continue;
      queue.addAll(_importsOf(current));
    }

    final orphans = (all.difference(reachable).toList()..sort())
        .where((path) => !_allowed.containsKey(path))
        .toList();

    expect(
      orphans,
      isEmpty,
      reason:
          'These files are not reachable from lib/main.dart and are not in the '
          'exception list. Either import them, delete them, or add them to '
          '_allowed with the reason:\n${orphans.join('\n')}',
    );

    // An exception that no longer applies is noise that hides the next one.
    final stale = _allowed.keys
        .where((path) => !all.contains(path) || reachable.contains(path))
        .toList();
    expect(stale, isEmpty, reason: 'stale exceptions: $stale');
  });
}
