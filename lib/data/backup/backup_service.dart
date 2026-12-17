import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../../core/backup/backup_crypto.dart';
import '../db/app_database.dart';

/// A whole-database backup, encrypted with a password the user chooses.
///
/// The payload is a zip holding `manifest.json` and `data.json`: every table's
/// rows exactly as SQLite stores them, so a restore puts the database back the
/// way it was, not an approximation of it.
class BackupService {
  BackupService(this._db);

  final AppDatabase _db;

  static const formatName = 'joesph-backup';
  static const jsonFormatName = 'joesph-json';

  Future<Uint8List> createBackup({
    required String password,
    required String appVersion,
    int iterations = defaultIterations,
  }) async {
    final tables = await _dumpTables();

    final manifest = {
      'format': formatName,
      'formatVersion': 1,
      'appVersion': appVersion,
      'schemaVersion': _db.schemaVersion,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'counts': {
        for (final entry in tables.entries) entry.key: entry.value.length,
      },
    };

    final archive = Archive();
    void add(String name, String content) {
      final bytes = utf8.encode(content);
      archive.addFile(ArchiveFile(name, bytes.length, bytes));
    }

    add('manifest.json', const JsonEncoder.withIndent('  ').convert(manifest));
    add('data.json', jsonEncode(tables));
    final zipped = Uint8List.fromList(ZipEncoder().encode(archive));

    return encryptBackup(
      payload: zipped,
      password: password,
      iterations: iterations,
    );
  }

  Future<BackupPreview> inspect({
    required Uint8List bytes,
    required String password,
  }) async {
    final data = _decode(bytes, password);
    return _preview(data);
  }

  /// Replaces the current database contents with the backup's.
  ///
  /// Foreign keys are switched off for the swap so the order of tables does not
  /// matter, then back on. Everything happens in one transaction: either the
  /// whole backup lands or nothing changes.
  Future<BackupPreview> restore({
    required Uint8List bytes,
    required String password,
  }) async {
    return _replace(_decode(bytes, password));
  }

  /// A plain JSON copy of the same content, for moving data between installs
  /// by hand. It is not encrypted, and the screen says so before writing it.
  Future<Uint8List> exportJson({required String appVersion}) async {
    final tables = await _dumpTables();
    final payload = <String, Object?>{
      'manifest': {
        'format': jsonFormatName,
        'formatVersion': 1,
        'appVersion': appVersion,
        'schemaVersion': _db.schemaVersion,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'counts': {
          for (final entry in tables.entries) entry.key: entry.value.length,
        },
      },
      'tables': tables,
    };
    return Uint8List.fromList(utf8.encode(jsonEncode(payload)));
  }

  Future<BackupPreview> inspectJson({required Uint8List bytes}) async {
    return _preview(_decodeJson(bytes));
  }

  Future<BackupPreview> restoreJson({required Uint8List bytes}) async {
    return _replace(_decodeJson(bytes));
  }

  Future<Map<String, List<Map<String, Object?>>>> _dumpTables() async {
    final tables = <String, List<Map<String, Object?>>>{};
    for (final table in _db.allTables) {
      final name = table.actualTableName;
      final rows = await _db.customSelect('SELECT * FROM "$name"').get();
      tables[name] = [for (final row in rows) row.data];
    }
    return tables;
  }

  Future<BackupPreview> _replace(_BackupData data) async {
    final known = {for (final table in _db.allTables) table.actualTableName};
    final unknown =
        data.rows.keys.where((name) => !known.contains(name)).toList();
    if (unknown.isNotEmpty) {
      throw BackupFormatException(
        'This backup contains tables this version of the app does not know: '
        '${unknown.join(', ')}.',
      );
    }

    await _db.customStatement('PRAGMA foreign_keys = OFF');
    try {
      await _db.transaction(() async {
        for (final table in known) {
          await _db.customStatement('DELETE FROM "$table"');
        }
        for (final entry in data.rows.entries) {
          for (final row in entry.value) {
            if (row.isEmpty) continue;
            final columns = row.keys.toList();
            final placeholders = List.filled(columns.length, '?').join(', ');
            final quoted = columns.map((c) => '"$c"').join(', ');
            await _db.customStatement(
              'INSERT INTO "${entry.key}" ($quoted) VALUES ($placeholders)',
              row.values.toList(),
            );
          }
        }
      });
    } finally {
      await _db.customStatement('PRAGMA foreign_keys = ON');
    }

    return _preview(data);
  }

  BackupPreview _preview(_BackupData data) {
    final counts = <String, int>{
      for (final entry in data.rows.entries) entry.key: entry.value.length,
    };
    return BackupPreview(
      manifest: data.manifest,
      counts: counts,
      totalRows: counts.values.fold<int>(0, (sum, count) => sum + count),
    );
  }

  _BackupData _decodeJson(Uint8List bytes) {
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw BackupFormatException('That file is not valid JSON.');
    }
    if (decoded is! Map) {
      throw BackupFormatException('That file is not a JOESPH export.');
    }
    final manifest = decoded['manifest'];
    if (manifest is! Map || manifest['format'] != jsonFormatName) {
      throw BackupFormatException('That file is not a JOESPH export.');
    }
    final tables = decoded['tables'];
    if (tables is! Map) {
      throw BackupFormatException('The export is missing its contents.');
    }
    return _BackupData(
      manifest: manifest.cast<String, dynamic>(),
      rows: {
        for (final entry in tables.entries)
          entry.key as String: [
            for (final row in (entry.value as List))
              (row as Map).cast<String, Object?>(),
          ],
      },
    );
  }

  _BackupData _decode(Uint8List bytes, String password) {
    final Uint8List payload;
    try {
      payload = decryptBackup(bytes, password);
    } catch (_) {
      // A wrong password fails the authentication tag. The screen shows this
      // as a wrong password, not as a crash.
      throw BackupFormatException('wrong-password');
    }
    final archive = ZipDecoder().decodeBytes(payload);
    String? manifestText;
    String? dataText;
    for (final file in archive) {
      if (!file.isFile) continue;
      final content = utf8.decode(file.content as List<int>);
      if (file.name == 'manifest.json') manifestText = content;
      if (file.name == 'data.json') dataText = content;
    }
    if (manifestText == null || dataText == null) {
      throw BackupFormatException('The backup is missing its contents.');
    }
    final manifest = jsonDecode(manifestText) as Map<String, dynamic>;
    if (manifest['format'] != formatName) {
      throw BackupFormatException('That is not a JOESPH backup.');
    }
    final decoded = jsonDecode(dataText) as Map<String, dynamic>;
    return _BackupData(
      manifest: manifest,
      rows: {
        for (final entry in decoded.entries)
          entry.key: [
            for (final row in (entry.value as List))
              (row as Map).cast<String, Object?>(),
          ],
      },
    );
  }
}

class _BackupData {
  _BackupData({required this.manifest, required this.rows});

  final Map<String, dynamic> manifest;
  final Map<String, List<Map<String, Object?>>> rows;
}

/// What a backup holds, shown before a restore is allowed.
class BackupPreview {
  const BackupPreview({
    required this.manifest,
    required this.counts,
    required this.totalRows,
  });

  final Map<String, dynamic> manifest;
  final Map<String, int> counts;
  final int totalRows;

  String get appVersion => (manifest['appVersion'] as String?) ?? '—';
  String get createdAt => (manifest['createdAt'] as String?) ?? '—';
  int get schemaVersion => (manifest['schemaVersion'] as int?) ?? 0;
}

/// Writes the encrypted bytes into [directory] and returns the file.
Future<File> writeBackupFile({
  required Uint8List bytes,
  required Directory directory,
  DateTime? now,
}) async {
  final stamp = now ?? DateTime.now();
  final name =
      'joesph-backup-${stamp.year}${stamp.month.toString().padLeft(2, '0')}'
      '${stamp.day.toString().padLeft(2, '0')}-'
      '${stamp.hour.toString().padLeft(2, '0')}'
      '${stamp.minute.toString().padLeft(2, '0')}.joesph';
  final file = File('${directory.path}${Platform.pathSeparator}$name');
  await file.writeAsBytes(bytes, flush: true);
  return file;
}
