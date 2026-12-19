import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path_provider/path_provider.dart';

import 'db/app_database.dart';

/// One-time fix for items added before the app copied files into its own
/// storage.
///
/// The file picker leaves its copy in the app cache, and the app used to store
/// that path. Where the cache copy is still there, the file is moved into the
/// app's storage and the row is pointed at the copy. Where it is already gone,
/// the row is left alone: the screen says the file is missing, which is the
/// truth, and nothing pretends to repair it.
class StorageMigration {
  StorageMigration(this._db);

  final AppDatabase _db;

  /// The marker, so this runs once per install and never again.
  static const _marker = 'files_copied_v1';

  Future<void> runOnce({Directory? supportDirectory}) async {
    try {
      final done = await (_db.select(
        _db.settingsEntries,
      )..where((t) => t.key.equals(_marker))).getSingleOrNull();
      if (done != null) return;

      final support = supportDirectory ?? await getApplicationSupportDirectory();
      final booksDir = Directory('${support.path}/books');
      if (!booksDir.existsSync()) booksDir.createSync(recursive: true);
      final docsDir = Directory('${support.path}/files');
      if (!docsDir.existsSync()) docsDir.createSync(recursive: true);

      // Books.
      for (final row in await _db.select(_db.books).get()) {
        if (row.path.contains('${booksDir.path}/')) continue;
        final source = File(row.path);
        if (!source.existsSync()) continue;
        try {
          final copy = File('${booksDir.path}/book-${row.id}.pdf');
          await source.copy(copy.path);
          await (_db.update(_db.books)..where((t) => t.id.equals(row.id)))
              .write(
                BooksCompanion(
                  path: Value(copy.path),
                  sizeBytes: Value(copy.lengthSync()),
                ),
              );
        } catch (_) {
          // A row that cannot be moved keeps its old path and is reported as
          // missing, which is better than failing the whole migration.
        }
      }

      // Documents.
      for (final row in await _db.select(_db.documents).get()) {
        if (row.path.contains('${docsDir.path}/')) continue;
        final source = File(row.path);
        if (!source.existsSync()) continue;
        try {
          final name = row.path.split('/').last;
          final copy = File('${docsDir.path}/doc-${row.id}-$name');
          await source.copy(copy.path);
          await (_db.update(_db.documents)..where((t) => t.id.equals(row.id)))
              .write(
                DocumentsCompanion(
                  path: Value(copy.path),
                  sizeBytes: Value(copy.lengthSync()),
                ),
              );
        } catch (_) {
          // Same as above: the row keeps its path and says the file is gone.
        }
      }

      await _db
          .into(_db.settingsEntries)
          .insertOnConflictUpdate(
            SettingsEntriesCompanion.insert(key: _marker, value: 'done'),
          );
    } catch (_) {
      // The migration must never stop the app from opening.
    }
  }
}
