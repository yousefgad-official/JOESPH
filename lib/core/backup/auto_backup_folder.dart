import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Where the automatic backups live: the one place that decides.
///
/// It used to be decided twice, and the two answers disagreed: the backup
/// written at startup went to the private documents folder while the settings
/// screen showed, and shared from, the external one. "Share the latest backup"
/// then found nothing, and said nothing.
///
/// External storage first, because the user can reach it with a cable or a file
/// manager; the private app folder is the fallback.
Future<Directory> resolveAutoBackupFolder() async {
  try {
    final external = await getExternalStorageDirectory();
    if (external != null) {
      final folder = Directory('${external.path}/backups');
      await folder.create(recursive: true);
      return folder;
    }
  } catch (_) {
    // Fall through to the documents folder.
  }
  final documents = await getApplicationDocumentsDirectory();
  final folder = Directory('${documents.path}/backups');
  await folder.create(recursive: true);
  return folder;
}
