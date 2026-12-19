import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../data/backup/backup_service.dart';

/// The automatic backup: one encrypted file every few days, written by the app
/// itself, with the password kept in the platform's secure store rather than in
/// the database or in the source.
class AutoBackup {
  const AutoBackup._();

  static const String _passwordKey = 'joesph_auto_backup_password';

  /// A backup password has to survive being written down and typed again on a
  /// new device, so it is long on purpose.
  static const int minPasswordLength = 12;
  static const int keepFiles = 5;

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static Future<void> rememberPassword(String password) async {
    try {
      await _storage.write(key: _passwordKey, value: password);
    } catch (_) {
      // A platform with no secure store cannot keep the password; the backup
      // switch reports that rather than the app failing to start.
    }
  }

  static Future<String?> readPassword() async {
    try {
      return await _storage.read(key: _passwordKey);
    } catch (_) {
      return null;
    }
  }

  static Future<void> forgetPassword() async {
    try {
      await _storage.delete(key: _passwordKey);
    } catch (_) {
      // Nothing stored, nothing to forget.
    }
  }

  /// True when the last automatic backup is old enough, or when there has
  /// never been one. A clock that moved backwards counts as due.
  static bool isDue({
    required DateTime now,
    required DateTime? last,
    required int everyDays,
  }) {
    if (everyDays <= 0) return false;
    if (last == null) return true;
    if (now.isBefore(last)) return true;
    return now.difference(last).inDays >= everyDays;
  }

  /// Writes one encrypted backup and prunes the old ones. Returns the new file,
  /// or null when the password is missing (the user turned it off).
  static Future<File?> run({
    required BackupService service,
    required Directory directory,
    required String appVersion,
    String? password,
  }) async {
    final secret = password ?? await readPassword();
    if (secret == null || secret.isEmpty) return null;
    final passphrase = secret;
    final bytes = await service.createBackup(
      password: passphrase,
      appVersion: appVersion,
    );
    final folder = Directory('${directory.path}/backups');
    if (!await folder.exists()) await folder.create(recursive: true);
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final file = File('${folder.path}/$automaticPrefix$stamp.joesph');
    await writeFileAtomically(file, bytes);
    await prune(folder);
    return file;
  }

  /// The name [run] gives the files it writes.
  static const automaticPrefix = 'auto-';

  /// Keeps the newest [keepFiles] automatic backups.
  ///
  /// Only the files this class wrote are candidates. The folder can hold a
  /// backup the user took by hand, and pruning every `.joesph` in it deleted
  /// that copy to make room for an automatic one.
  static Future<void> prune(Directory folder, {int keep = keepFiles}) async {
    if (!await folder.exists()) return;
    final files = await folder
        .list()
        .where(
          (entity) =>
              entity is File &&
              entity.path.endsWith('.joesph') &&
              entity.uri.pathSegments.last.startsWith(automaticPrefix),
        )
        .cast<File>()
        .toList();
    files.sort((a, b) => b.path.compareTo(a.path));
    for (final file in files.skip(keep)) {
      try {
        await file.delete();
      } catch (_) {
        // A file that cannot be deleted is not worth failing the backup over.
      }
    }
  }
}
