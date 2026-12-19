import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' show TableUpdate, UpdateKind;
import 'package:pointycastle/export.dart';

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

  /// Columns that are secrets and must never leave the device in a backup.
  static const Map<String, Set<String>> _secretColumns = {
    'assistant_configs': {'api_key'},
  };

  /// Rows that are secrets. The app lock is a credential: it guards one device,
  /// so it must not travel in a file that leaves that device. It is stored as
  /// two rows of the settings table rather than as columns, which is why it is
  /// named here by key and not above by column.
  static const Map<String, Set<String>> _secretRowKeys = {
    'settings_entries': {'lock_pin_hash', 'lock_pin_salt'},
  };

  Future<Map<String, List<Map<String, Object?>>>> _dumpTables() {
    // One transaction, so the tables are read from one moment. Read one by one,
    // a write landing between two of them gives a backup where a transaction
    // points at an account the backup does not contain.
    return _db.transaction(() async {
      final tables = <String, List<Map<String, Object?>>>{};
      for (final table in _db.allTables) {
        final name = table.actualTableName;
        final rows = await _db.customSelect('SELECT * FROM "$name"').get();
        final secrets = _secretColumns[name];
        final secretKeys = _secretRowKeys[name];
        tables[name] = [
          for (final row in rows)
            if (secretKeys == null ||
                !secretKeys.contains(row.data['key'] as String?))
              {
                for (final entry in row.data.entries)
                  if (secrets == null || !secrets.contains(entry.key))
                    entry.key: entry.value,
              },
        ];
      }
      return tables;
    });
  }

  Future<BackupPreview> _replace(_BackupData data) async {
    final known = {for (final table in _db.allTables) table.actualTableName};
    final unknown =
        data.rows.keys.where((name) => !known.contains(name)).toList();
    if (unknown.isNotEmpty) {
      throw BackupFormatException(
        'This backup contains tables this version of the app does not know: '
        '${unknown.join(', ')}.',
        BackupProblem.newerFormat,
      );
    }
    // Columns too: an unknown column would fail halfway through the restore
    // with a raw SQL error instead of a sentence the user can act on.
    final columns = {
      for (final table in _db.allTables)
        table.actualTableName: {for (final column in table.$columns) column.name},
    };
    for (final entry in data.rows.entries) {
      final allowed = columns[entry.key]!;
      for (final row in entry.value) {
        final extra = row.keys.where((name) => !allowed.contains(name));
        if (extra.isNotEmpty) {
          throw BackupFormatException(
            'This backup has a column this version of the app does not know: '
            '${entry.key}.${extra.join(', ')}.',
            BackupProblem.newerFormat,
          );
        }
      }
    }

    // A backup written before the PIN was excluded still carries it. A restore
    // is not a way to put a lock on a device from a file: the rows are dropped
    // on the way in as well as on the way out.
    for (final entry in _secretRowKeys.entries) {
      final rows = data.rows[entry.key];
      if (rows == null) continue;
      rows.removeWhere((row) => entry.value.contains(row['key']));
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
    // customStatement writes straight to SQLite, so drift does not know the
    // tables changed and every screen keeps the rows it already had. Tell it,
    // once, for every table: the watchers re-read and the app shows the
    // restored data instead of the data it was showing before.
    _db.notifyUpdates({
      for (final table in _db.allTables)
        TableUpdate(table.actualTableName, kind: UpdateKind.update),
    });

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
      manifest: Map<String, dynamic>.from(manifest),
      rows: _rowsFrom(tables),
    );
  }

  /// Turns the decoded `tables` value into rows, checking every type on the way.
  ///
  /// Both readers go through this: the plain export checked each type and the
  /// encrypted one cast, so a file with the right shape and the wrong types
  /// threw a CastError at the user from one path and a sentence from the other.
  Map<String, List<Map<String, Object?>>> _rowsFrom(Object? tables) {
    if (tables is! Map) {
      throw BackupFormatException('The backup is missing its contents.');
    }
    final rows = <String, List<Map<String, Object?>>>{};
    for (final entry in tables.entries) {
      final name = entry.key;
      final value = entry.value;
      if (name is! String || value is! List) {
        throw BackupFormatException(
          'The backup has a table this app cannot read.',
        );
      }
      final tableRows = <Map<String, Object?>>[];
      for (final row in value) {
        if (row is! Map) {
          throw BackupFormatException(
            'The backup has a row this app cannot read in $name.',
          );
        }
        try {
          tableRows.add(Map<String, Object?>.from(row));
        } on TypeError {
          throw BackupFormatException(
            'The backup has a row this app cannot read in $name.',
          );
        }
      }
      rows[name] = tableRows;
    }
    return rows;
  }

  _BackupData _decode(Uint8List bytes, String password) {
    final Uint8List payload;
    try {
      payload = decryptBackup(bytes, password);
    } on BackupFormatException {
      // The file itself is wrong: wrong magic, a newer format, an impossible
      // work factor. Saying "wrong password" here would send the user looking
      // for a password that was never the problem.
      rethrow;
    } on InvalidCipherTextException {
      // The authentication tag did not open: that is a wrong password.
      throw BackupFormatException(
        'wrong-password',
        BackupProblem.wrongPassword,
      );
    } catch (error) {
      throw BackupFormatException(
        'That backup could not be read: $error',
        BackupProblem.corrupt,
      );
    }
    final archive = ZipDecoder().decodeBytes(payload);
    String? manifestText;
    String? dataText;
    for (final file in archive) {
      if (!file.isFile) continue;
      final text = utf8.decode(file.content);
      if (file.name == 'manifest.json') manifestText = text;
      if (file.name == 'data.json') dataText = text;
    }
    if (manifestText == null || dataText == null) {
      throw BackupFormatException('The backup is missing its contents.');
    }
    final Object? manifest;
    final Object? decoded;
    try {
      manifest = jsonDecode(manifestText);
      decoded = jsonDecode(dataText);
    } on FormatException {
      throw BackupFormatException(
        'That backup could not be read.',
        BackupProblem.corrupt,
      );
    }
    if (manifest is! Map || manifest['format'] != formatName) {
      throw BackupFormatException('That is not a JOESPH backup.');
    }
    return _BackupData(
      manifest: Map<String, dynamic>.from(manifest),
      rows: _rowsFrom(decoded),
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

/// Writes [bytes] to [file] without ever leaving a half-written file behind.
///
/// A direct write can be cut short by the app being killed or the disk filling
/// up, and what it leaves at that path is a truncated backup that looks like a
/// real one. The bytes go to a temporary file in the same directory and are
/// renamed over the target, and a rename on one filesystem either happened or
/// did not.
Future<File> writeFileAtomically(File file, List<int> bytes) async {
  final parent = file.parent;
  if (!await parent.exists()) await parent.create(recursive: true);
  final temporary = File('${file.path}.part');
  await temporary.writeAsBytes(bytes, flush: true);
  return temporary.rename(file.path);
}

/// Writes the encrypted bytes into [directory] and returns the file.
///
/// The name carries seconds, and a name already in use gets a counter rather
/// than being written over: two backups taken in the same minute are two
/// backups, and the second must not replace the first.
Future<File> writeBackupFile({
  required Uint8List bytes,
  required Directory directory,
  DateTime? now,
}) async {
  final stamp = now ?? DateTime.now();
  final separator = Platform.pathSeparator;
  final base =
      'joesph-backup-${stamp.year}${stamp.month.toString().padLeft(2, '0')}'
      '${stamp.day.toString().padLeft(2, '0')}-'
      '${stamp.hour.toString().padLeft(2, '0')}'
      '${stamp.minute.toString().padLeft(2, '0')}'
      '${stamp.second.toString().padLeft(2, '0')}';
  var file = File('${directory.path}$separator$base.joesph');
  var copy = 2;
  while (await file.exists()) {
    file = File('${directory.path}$separator$base-$copy.joesph');
    copy++;
  }
  return writeFileAtomically(file, bytes);
}
