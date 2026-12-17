/// Income and expense categories are kept apart so a category can never be
/// used on the wrong side of the ledger.
enum CategoryKind { income, expense }

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.kind,
    required this.colorHex,
    required this.iconKey,
    this.archived = false,
    required this.createdAt,
  });

  final String id;
  final String name;
  final CategoryKind kind;
  final String colorHex;
  final String iconKey;
  final bool archived;
  final DateTime createdAt;

  Category copyWith({
    String? name,
    CategoryKind? kind,
    String? colorHex,
    String? iconKey,
    bool? archived,
  }) {
    return Category(
      id: id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      colorHex: colorHex ?? this.colorHex,
      iconKey: iconKey ?? this.iconKey,
      archived: archived ?? this.archived,
      createdAt: createdAt,
    );
  }
}
