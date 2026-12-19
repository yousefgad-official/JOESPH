import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';

/// Records an audit line without letting it hold up the screen.
///
/// The trail is a record of what happened, not part of making it happen. If
/// that write hangs or fails, the row is already saved and the user still
/// needs their confirmation and their screen back. Awaiting it first is how a
/// second tap becomes a duplicate: the editor stays open over a saved row.
void recordAudit(WidgetRef ref, String kind, String detail) {
  unawaited(
    ref
        .read(auditRepositoryProvider)
        .record(kind, detail)
        .catchError((Object error) {
          // ignore: avoid_print
          print('audit line "$kind" was not recorded: $error');
        }),
  );
}
