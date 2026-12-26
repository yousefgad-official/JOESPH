import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/category_labels.dart';
import '../../core/l10n/keys.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/category.dart';
import '../../domain/repositories/category_repository.dart';
import '../common/page_scaffold.dart';

/// The categories the user's money is filed under.
///
/// The starter list shipped with the app and could not be added to, so every
/// expense had to be squeezed into one of twelve names somebody else chose.
/// This screen is where a person writes their own, in both directions: an
/// expense kind and an income kind.
class CategoriesPage extends ConsumerWidget {
  const CategoriesPage({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CategoriesPage()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = context.strings;
    final List<Category> all =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final List<Category> expenses =
        all.where((Category c) => c.kind == CategoryKind.expense).toList();
    final List<Category> incomes =
        all.where((Category c) => c.kind == CategoryKind.income).toList();

    return PageScaffold(
      title: s.t(S.categoriesTitle),
      actions: <Widget>[
        FilledButton.icon(
          onPressed: () => _edit(context, ref, null),
          icon: const Icon(Icons.add, size: 18),
          label: Text(s.t(S.categoryNew)),
        ),
      ],
      // A transparent Material: the rows are ListTiles, and a ListTile outside
      // a Material has no ink to paint on and throws.
      child: Material(
        type: MaterialType.transparency,
        child: ListView(
          padding: const EdgeInsets.only(bottom: Space.xxl),
          children: <Widget>[
            _group(context, ref, s.t(S.categoryExpenses), expenses),
            const SizedBox(height: Space.l),
            _group(context, ref, s.t(S.categoryIncomes), incomes),
          ],
        ),
      ),
    );
  }

  Widget _group(
    BuildContext context,
    WidgetRef ref,
    String title,
    List<Category> items,
  ) {
    final AppStrings s = context.strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: Space.s),
          child: Text(title, style: Theme.of(context).textTheme.titleSmall),
        ),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s),
            child: Text(
              s.t(S.categoryNone),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          )
        else
          for (final Category category in items)
            ListTile(
              leading: CircleAvatar(
                backgroundColor: _color(category.colorHex),
                child: Icon(
                  _icon(category.iconKey),
                  size: 18,
                  color: Colors.white,
                ),
              ),
              title: Text(
                categoryLabel(
                  id: category.id,
                  storedName: category.name,
                  strings: s,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  IconButton(
                    tooltip: s.t(L.edit),
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: () => _edit(context, ref, category),
                  ),
                  IconButton(
                    tooltip: s.t(L.delete),
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: () => _delete(context, ref, category),
                  ),
                ],
              ),
            ),
      ],
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Category? existing) async {
    final Category? result = await showDialog<Category>(
      context: context,
      builder: (BuildContext ctx) => _CategoryDialog(existing: existing),
    );
    if (result == null) {
      return;
    }
    await ref.read(categoryRepositoryProvider).save(result);
  }

  /// Deleting a category that still holds transactions asks where they go
  /// first. Nothing is ever deleted along with it.
  Future<void> _delete(BuildContext context, WidgetRef ref, Category category) async {
    final AppStrings s = context.strings;
    final CategoryRepository repository = ref.read(categoryRepositoryProvider);
    final int used = await repository.transactionCount(category.id);

    if (!context.mounted) {
      return;
    }
    if (used == 0) {
      final bool? confirmed = await showDialog<bool>(
        context: context,
        builder: (BuildContext ctx) => AlertDialog(
          title: Text(s.t(S.categoryDeleteTitle)),
          content: Text(s.t(S.categoryDeleteBody)),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(s.t(L.cancel)),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(s.t(L.delete)),
            ),
          ],
        ),
      );
      if (confirmed == true) {
        await repository.remove(category.id);
      }
      return;
    }

    final List<Category> others = (await repository.getCategories(
      kind: category.kind,
    ))
        .where((Category c) => c.id != category.id)
        .toList();
    if (!context.mounted) {
      return;
    }
    final String? target = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(s.t(S.categoryMoveTitle)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(s.t(S.categoryMoveBody).replaceAll('{count}', '$used')),
            const SizedBox(height: Space.s),
            for (final Category other in others)
              ListTile(
                dense: true,
                leading: Icon(_icon(other.iconKey), size: 18),
                title: Text(
                  categoryLabel(
                    id: other.id,
                    storedName: other.name,
                    strings: s,
                  ),
                ),
                onTap: () => Navigator.of(ctx).pop(other.id),
              ),
            ListTile(
              dense: true,
              leading: const Icon(Icons.help_outline, size: 18),
              title: Text(s.t(S.categoryUncategorised)),
              onTap: () => Navigator.of(ctx).pop(_uncategorised),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.t(L.cancel)),
          ),
        ],
      ),
    );
    if (target == null) {
      return;
    }
    await repository.remove(
      category.id,
      reassignTo: target == _uncategorised ? null : target,
    );
  }

  /// A sentinel for "leave the transactions with no category", which is not the
  /// same thing as the user closing the dialog (a null result).
  static const String _uncategorised = '__none__';

  static Color _color(String hex) {
    final String value = hex.replaceAll('#', '');
    final int parsed = int.tryParse(value, radix: 16) ?? 0x2857EC;
    return Color(0xFF000000 | parsed);
  }

  static IconData _icon(String key) {
    return switch (key) {
      'restaurant' => Icons.restaurant,
      'directions_car' => Icons.directions_car,
      'receipt_long' => Icons.receipt_long,
      'shopping_bag' => Icons.shopping_bag,
      'health_and_safety' => Icons.health_and_safety,
      'school' => Icons.school,
      'home' => Icons.home,
      'payments' => Icons.payments,
      'work' => Icons.work,
      'card_giftcard' => Icons.card_giftcard,
      'savings' => Icons.savings,
      'more_horiz' => Icons.more_horiz,
      _ => Icons.wallet,
    };
  }
}

/// The add/edit form. It returns the category to save, and writes nothing
/// itself: the caller owns the repository.
class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({this.existing});

  final Category? existing;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  late final TextEditingController _name =
      TextEditingController(text: widget.existing?.name ?? '');
  late CategoryKind _kind = widget.existing?.kind ?? CategoryKind.expense;
  late String _color = widget.existing?.colorHex ?? '#2857EC';
  late String _iconKey = widget.existing?.iconKey ?? 'wallet';

  static const List<String> _colors = <String>[
    '#2857EC', '#23865A', '#C88724', '#C44747', '#8C6BB1', '#2E9CA8',
  ];
  static const List<String> _icons = <String>[
    'wallet', 'restaurant', 'directions_car', 'receipt_long', 'shopping_bag',
    'health_and_safety', 'school', 'home', 'payments', 'work', 'savings',
  ];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = context.strings;
    return AlertDialog(
      title: Text(
        widget.existing == null ? s.t(S.categoryNew) : s.t(S.categoryEdit),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            TextField(
              controller: _name,
              autofocus: true,
              decoration: InputDecoration(labelText: s.t(S.categoryName)),
            ),
            const SizedBox(height: Space.m),
            SegmentedButton<CategoryKind>(
              segments: <ButtonSegment<CategoryKind>>[
                ButtonSegment<CategoryKind>(
                  value: CategoryKind.expense,
                  label: Text(s.t(S.categoryExpenses)),
                  icon: const Icon(Icons.arrow_upward, size: 16),
                ),
                ButtonSegment<CategoryKind>(
                  value: CategoryKind.income,
                  label: Text(s.t(S.categoryIncomes)),
                  icon: const Icon(Icons.arrow_downward, size: 16),
                ),
              ],
              selected: <CategoryKind>{_kind},
              onSelectionChanged: (Set<CategoryKind> value) =>
                  setState(() => _kind = value.first),
            ),
            const SizedBox(height: Space.s),
            Wrap(
              spacing: 8,
              children: <Widget>[
                for (final String color in _colors)
                  GestureDetector(
                    onTap: () => setState(() => _color = color),
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: CategoriesPage._color(color),
                      child: _color == color
                          ? const Icon(Icons.check, size: 14, color: Colors.white)
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Space.s),
            Wrap(
              spacing: 4,
              children: <Widget>[
                for (final String icon in _icons)
                  IconButton(
                    onPressed: () => setState(() => _iconKey = icon),
                    icon: Icon(
                      CategoriesPage._icon(icon),
                      size: 20,
                      color: _iconKey == icon
                          ? Theme.of(context).colorScheme.primary
                          : null,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.t(L.cancel)),
        ),
        FilledButton(
          onPressed: () {
            final String name = _name.text.trim();
            if (name.isEmpty) {
              return;
            }
            final DateTime now = DateTime.now();
            final Category value = widget.existing == null
                ? Category(
                    id: 'cat-${now.microsecondsSinceEpoch}',
                    name: name,
                    kind: _kind,
                    colorHex: _color,
                    iconKey: _iconKey,
                    createdAt: now,
                  )
                : widget.existing!.copyWith(
                    name: name,
                    kind: _kind,
                    colorHex: _color,
                    iconKey: _iconKey,
                  );
            Navigator.of(context).pop(value);
          },
          child: Text(s.t(L.save)),
        ),
      ],
    );
  }
}
