import '../models/category.dart';

abstract class CategoryRepository {
  Stream<List<Category>> watchCategories({
    CategoryKind? kind,
    bool includeArchived = false,
  });

  Future<List<Category>> getCategories({
    CategoryKind? kind,
    bool includeArchived = false,
  });

  Future<Category?> findById(String id);

  Future<void> save(Category category);

  /// Inserts the starter categories once, so a new user can record a
  /// transaction immediately. Does nothing if categories already exist.
  Future<void> ensureDefaults();
}
