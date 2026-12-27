import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../design/design.dart';

/// One line of a file's own outline, flattened for the drawer.
class ReaderOutlineEntry {
  const ReaderOutlineEntry({
    required this.title,
    required this.page,
    this.depth = 0,
  });

  final String title;
  final int page;
  final int depth;
}

/// Flattens the outline the file carries into the lines the drawer draws.
///
/// A scanned book has no outline at all, and a damaged one is not a damaged
/// book: both come back as an empty list, and the drawer falls back to the page
/// list it has.
Future<List<ReaderOutlineEntry>> loadOutline(PdfDocument document) async {
  final collected = <ReaderOutlineEntry>[];
  try {
    final nodes = await document.loadOutline();
    void walk(List<PdfOutlineNode> level, int depth) {
      for (final node in level) {
        final title = node.title.trim();
        final page = node.dest?.pageNumber;
        if (title.isNotEmpty && page != null && page > 0) {
          collected.add(
            ReaderOutlineEntry(title: title, page: page, depth: depth),
          );
        }
        if (node.children.isNotEmpty) walk(node.children, depth + 1);
      }
    }

    walk(nodes, 0);
  } catch (_) {
    return const <ReaderOutlineEntry>[];
  }
  return collected;
}

/// The contents drawer shared by the two PDF readers: the file's own outline
/// when it has one, and the page list when it does not.
class BookOutlineDrawer extends StatelessWidget {
  const BookOutlineDrawer({
    super.key,
    required this.page,
    required this.pages,
    required this.bookmarks,
    required this.outline,
    required this.outlineDone,
    required this.onPick,
  });

  final int page;
  final int pages;
  final Set<int> bookmarks;
  final List<ReaderOutlineEntry> outline;
  final bool outlineDone;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final c = context.colors;
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(Space.l),
              child: Text(
                strings.t(L.readerOutline),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            if (bookmarks.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: Space.l,
                  end: Space.l,
                  bottom: Space.xs,
                ),
                child: Text(
                  strings.t(L.readerBookmarks),
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.l),
                child: Wrap(
                  spacing: Space.s,
                  runSpacing: Space.xs,
                  children: [
                    for (final marked in (bookmarks.toList()..sort()))
                      AppChip(
                        label: Numerals.count(
                          marked,
                          isArabic: strings.isArabic,
                        ),
                        compact: true,
                        selected: marked == page,
                        onTap: () => onPick(marked),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: Space.m),
            ],
            Expanded(child: _contents(context, strings, c)),
          ],
        ),
      ),
    );
  }

  Widget _contents(BuildContext context, AppStrings strings, JoesphColors c) {
    if (!outlineDone) {
      return const Center(child: CircularProgressIndicator());
    }
    if (outline.isNotEmpty) {
      return ListView.builder(
        itemCount: outline.length,
        itemBuilder: (context, index) {
          final item = outline[index];
          final here = item.page == page;
          return ListTile(
            dense: true,
            selected: here,
            contentPadding: EdgeInsetsDirectional.only(
              start: Space.l + Space.m * item.depth,
              end: Space.l,
            ),
            title: Text(
              item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: here ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            trailing: Text(
              Numerals.count(item.page, isArabic: strings.isArabic),
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: c.textSecondary),
            ),
            onTap: () => onPick(item.page),
          );
        },
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.l),
          child: Text(
            strings.t(L.readerNoOutline),
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
        ),
        const SizedBox(height: Space.m),
        Expanded(
          child: pages == 0
              ? const SizedBox.shrink()
              : ListView.builder(
                  itemCount: pages,
                  itemBuilder: (context, index) => ListTile(
                    dense: true,
                    selected: index + 1 == page,
                    title: Text(
                      Numerals.count(index + 1, isArabic: strings.isArabic),
                    ),
                    onTap: () => onPick(index + 1),
                  ),
                ),
        ),
      ],
    );
  }
}
