import '../models/document_item.dart';

/// The local document library.
abstract class DocumentRepository {
  Stream<List<DocumentItem>> watch({String query = '', bool favouritesOnly = false});

  Future<DocumentItem> add({
    required String path,
    required String title,
    DocumentKind? kind,
    int sizeBytes,
  });

  Future<void> remove(String id);

  Future<void> toggleFavourite(String id);

  Future<void> markOpened(String id);

  /// Renames the library entry. The file on disk keeps its own name: the user
  /// is labelling their copy, not moving anything.
  Future<void> rename(String id, String title);
}
