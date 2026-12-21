import 'package:drift/drift.dart';

import '../../domain/models/category.dart';
import '../../domain/repositories/category_repository.dart';
import '../db/app_database.dart';

class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Category>> watchCategories({
    CategoryKind? kind,
    bool includeArchived = false,
  }) {
    final query = _db.select(_db.categories)
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    if (kind != null) {
      query.where((t) => t.kind.equalsValue(kind));
    }
    if (!includeArchived) {
      query.where((t) => t.archived.equals(false));
    }
    return query.watch().map(
      (rows) => rows.map(_toDomain).toList(growable: false),
    );
  }

  @override
  Future<List<Category>> getCategories({
    CategoryKind? kind,
    bool includeArchived = false,
  }) async {
    final query = _db.select(_db.categories)
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    if (kind != null) {
      query.where((t) => t.kind.equalsValue(kind));
    }
    if (!includeArchived) {
      query.where((t) => t.archived.equals(false));
    }
    final rows = await query.get();
    return rows.map(_toDomain).toList(growable: false);
  }

  @override
  Future<Category?> findById(String id) async {
    final row = await (_db.select(
      _db.categories,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<void> save(Category category) async {
    await _db
        .into(_db.categories)
        .insertOnConflictUpdate(
          CategoriesCompanion.insert(
            id: category.id,
            name: category.name,
            kind: category.kind,
            createdAt: category.createdAt,
            colorHex: Value(category.colorHex),
            iconKey: Value(category.iconKey),
            archived: Value(category.archived),
          ),
        );
  }

  @override
  Future<int> transactionCount(String categoryId) async {
    final count = _db.txnEntries.id.count();
    final row = await (_db.selectOnly(_db.txnEntries)
          ..addColumns(<Expression<Object>>[count])
          ..where(_db.txnEntries.categoryId.equals(categoryId)))
        .getSingle();
    return row.read(count) ?? 0;
  }

  @override
  Future<void> remove(String categoryId, {String? reassignTo}) async {
    await _db.transaction(() async {
      // The rows move first: a transaction that pointed at a category that no
      // longer exists would show up as uncategorised anyway, but doing it in
      // this order means the delete can never leave a dangling reference even
      // if it is interrupted.
      await (_db.update(_db.txnEntries)
            ..where((t) => t.categoryId.equals(categoryId)))
          .write(TxnEntriesCompanion(categoryId: Value(reassignTo)));
      await (_db.delete(_db.categories)
            ..where((t) => t.id.equals(categoryId)))
          .go();
    });
  }

  @override
  Future<void> ensureDefaults() async {
    final existing = await _db.select(_db.categories).get();
    if (existing.isNotEmpty) return;
    final now = DateTime.now();
    final defaults = <CategoriesCompanion>[
      _seed('cat-food', 'طعام ومشروبات', CategoryKind.expense, '#2857EC', 'restaurant', now),
      _seed('cat-transport', 'مواصلات', CategoryKind.expense, '#4E79A7', 'directions_car', now),
      _seed('cat-bills', 'فواتير', CategoryKind.expense, '#C88724', 'receipt_long', now),
      _seed('cat-shopping', 'مشتريات', CategoryKind.expense, '#8C6BB1', 'shopping_bag', now),
      _seed('cat-health', 'صحة', CategoryKind.expense, '#C44747', 'health_and_safety', now),
      _seed('cat-education', 'تعليم', CategoryKind.expense, '#2E9CA8', 'school', now),
      _seed('cat-home', 'منزل', CategoryKind.expense, '#23865A', 'home', now),
      _seed('cat-other-expense', 'أخرى', CategoryKind.expense, '#7A8794', 'more_horiz', now),
      _seed('cat-salary', 'راتب', CategoryKind.income, '#23865A', 'payments', now),
      _seed('cat-freelance', 'عمل حر', CategoryKind.income, '#2857EC', 'work', now),
      _seed('cat-gift', 'هدية', CategoryKind.income, '#8C6BB1', 'card_giftcard', now),
      _seed('cat-other-income', 'دخل آخر', CategoryKind.income, '#4E79A7', 'savings', now),
    ];
    await _db.batch((batch) => batch.insertAll(_db.categories, defaults));
  }

  CategoriesCompanion _seed(
    String id,
    String name,
    CategoryKind kind,
    String colorHex,
    String iconKey,
    DateTime now,
  ) {
    return CategoriesCompanion.insert(
      id: id,
      name: name,
      kind: kind,
      createdAt: now,
      colorHex: Value(colorHex),
      iconKey: Value(iconKey),
    );
  }

  Category _toDomain(CategoryRow row) => Category(
    id: row.id,
    name: row.name,
    kind: row.kind,
    colorHex: row.colorHex,
    iconKey: row.iconKey,
    archived: row.archived,
    createdAt: row.createdAt,
  );
}
