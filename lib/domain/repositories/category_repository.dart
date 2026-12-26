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

  /// How many transactions point at this category. A delete has to know
  /// before it asks the user where those rows should go.
  Future<int> transactionCount(String categoryId);

  /// Removes the category. With [reassignTo] the transactions move to that
  /// category first; without it they become uncategorised. A transaction is
  /// never deleted with its category.
  Future<void> remove(String categoryId, {String? reassignTo});

  /// Inserts the starter categories once, so a new user can record a
  /// transaction immediately. Does nothing if categories already exist.
  Future<void> ensureDefaults();
}
