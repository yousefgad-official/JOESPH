import 'dart:io';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/document_item.dart';
import '../../domain/repositories/document_repository.dart';
import '../db/app_database.dart';

class DriftDocumentRepository implements DocumentRepository {
  DriftDocumentRepository(this._db);

  final AppDatabase _db;

  DocumentItem _toModel(DocumentRow row) => DocumentItem(
    id: row.id,
    path: row.path,
    title: row.title,
    kind: row.kind,
    sizeBytes: row.sizeBytes,
    favourite: row.favourite,
    addedAt: row.addedAt,
    openedAt: row.openedAt,
  );

  @override
  Stream<List<DocumentItem>> watch({
    String query = '',
    bool favouritesOnly = false,
  }) {
    final select = _db.select(_db.documents)
      ..orderBy([
        (t) => OrderingTerm.desc(t.openedAt),
        (t) => OrderingTerm.desc(t.addedAt),
      ]);
    if (favouritesOnly) {
      select.where((t) => t.favourite.equals(true));
    }
    final trimmed = query.trim();
    if (trimmed.isNotEmpty) {
      select.where((t) => t.title.lower().contains(trimmed.toLowerCase()));
    }
    return select.watch().map((rows) => rows.map(_toModel).toList());
  }

  @override
  Future<DocumentItem> add({
    required String path,
    required String title,
    DocumentKind? kind,
    int sizeBytes = 0,
  }) async {
    final existing =
        await (_db.select(_db.documents)..where((t) => t.path.equals(path)))
            .getSingleOrNull();
    if (existing != null) return _toModel(existing);

    final id = const Uuid().v4();
    await _db
        .into(_db.documents)
        .insert(
          DocumentsCompanion.insert(
            id: id,
            path: path,
            title: title,
            kind: kind ?? DocumentItem.kindFromPath(path),
            sizeBytes: Value(sizeBytes),
            addedAt: DateTime.now(),
          ),
        );
    final row = await (_db.select(_db.documents)..where((t) => t.id.equals(id)))
        .getSingle();
    return _toModel(row);
  }

  @override
  Future<void> remove(String id) async {
    final row = await (_db.select(
      _db.documents,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    await (_db.delete(_db.documents)..where((t) => t.id.equals(id))).go();
    // A document the app copied into its own storage goes with the row; a file
    // the user keeps elsewhere is theirs and is left alone.
    final path = row?.path;
    if (path != null && path.contains('/files/')) {
      final file = File(path);
      if (file.existsSync()) {
        try {
          await file.delete();
        } catch (_) {
          // A file that cannot be deleted is not worth failing the removal.
        }
      }
    }
  }

  @override
  Future<void> toggleFavourite(String id) async {
    final row = await (_db.select(_db.documents)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return;
    await (_db.update(_db.documents)..where((t) => t.id.equals(id))).write(
      DocumentsCompanion(favourite: Value(!row.favourite)),
    );
  }

  @override
  Future<void> rename(String id, String title) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    await (_db.update(_db.documents)..where((t) => t.id.equals(id))).write(
      DocumentsCompanion(title: Value(trimmed)),
    );
  }

  @override
  Future<void> markOpened(String id) async {
    await (_db.update(_db.documents)..where((t) => t.id.equals(id))).write(
      DocumentsCompanion(openedAt: Value(DateTime.now())),
    );
  }
}
