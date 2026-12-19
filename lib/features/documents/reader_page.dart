import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/book.dart';

/// The reader: one page at a time, the page number always visible, and the
/// chrome out of the way. The pages themselves come from the PDF engine; until
/// it is connected the page surface says so instead of showing an invented
/// page.
class ReaderPage extends ConsumerStatefulWidget {
  const ReaderPage({super.key, required this.book});

  final Book book;

  @override
  ConsumerState<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends ConsumerState<ReaderPage> {
  late final PageController _pages = PageController(
    initialPage: widget.book.lastPage == 0 ? 0 : widget.book.lastPage - 1,
  );
  late int _page = _pages.initialPage + 1;
  bool _readingMode = false;
  final Set<int> _bookmarks = {};

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// Remembers the page, so the book reopens where it was left and the library
  /// row shows how far it got.
  void _remember() {
    ref.read(bookRepositoryProvider).saveProgress(widget.book.id, _page);
  }

  void _goTo(int page) {
    final target = page.clamp(1, widget.book.pages);
    _pages.jumpToPage(target - 1);
    setState(() => _page = target);
    _remember();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final c = context.colors;
    final isArabic = strings.isArabic;
    // A book turns the way its own script does, not the way the interface does.
    final bookIsRtl = isArabic;

    final pageColor = _readingMode ? const Color(0xFF1C1E25) : c.surface;
    final ink = _readingMode ? const Color(0xFFE8E2D4) : c.textPrimary;

    return Scaffold(
      backgroundColor: _readingMode ? const Color(0xFF14161B) : c.bg,
      endDrawer: _OutlineDrawer(
        book: widget.book,
        page: _page,
        onPick: (page) {
          Navigator.of(context).pop();
          _goTo(page);
        },
      ),
      body: SafeArea(
        child: Builder(
          builder: (innerContext) => Column(
            children: [
              _TopBar(
                title: widget.book.title,
                page: _page,
                pages: widget.book.pages,
                bookmarked: _bookmarks.contains(_page),
                readingMode: _readingMode,
                ink: ink,
                onBack: () {
                _remember();
                Navigator.of(context).maybePop();
              },
                onBookmark: () => setState(() {
                  if (!_bookmarks.add(_page)) _bookmarks.remove(_page);
                }),
                onReadingMode: () =>
                    setState(() => _readingMode = !_readingMode),
                onOutline: () => Scaffold.of(innerContext).openEndDrawer(),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  reverse: bookIsRtl,
                  itemCount: widget.book.pages,
                  onPageChanged: (index) {
                  setState(() => _page = index + 1);
                  _remember();
                },
                  itemBuilder: (context, index) => Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.s,
                      vertical: Space.s,
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: pageColor,
                        borderRadius: BorderRadius.circular(Radii.md),
                        border: Border.all(color: c.border),
                      ),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(Space.xl),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.picture_as_pdf_outlined,
                                size: 28,
                                color: ink.withValues(alpha: 0.35),
                              ),
                              const SizedBox(height: Space.m),
                              Text(
                                strings.t(L.readerEnginePending),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: ink.withValues(alpha: 0.7),
                                  height: 1.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              _PageBar(
                page: _page,
                pages: widget.book.pages,
                isArabic: isArabic,
                onChanged: _goTo,
                ink: ink,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.page,
    required this.pages,
    required this.bookmarked,
    required this.readingMode,
    required this.ink,
    required this.onBack,
    required this.onBookmark,
    required this.onReadingMode,
    required this.onOutline,
  });

  final String title;
  final int page;
  final int pages;
  final bool bookmarked;
  final bool readingMode;
  final Color ink;
  final VoidCallback onBack;
  final VoidCallback onBookmark;
  final VoidCallback onReadingMode;
  final VoidCallback onOutline;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.s, Space.s, Space.s, Space.xs),
      child: Row(
        children: [
          IconButton(
            tooltip: strings.t(L.back),
            onPressed: onBack,
            icon: Icon(Icons.arrow_back, color: ink),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(color: ink),
                ),
                Text(
                  '${Numerals.count(page, isArabic: strings.isArabic)} / '
                  '${Numerals.count(pages, isArabic: strings.isArabic)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: ink.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: strings.t(L.readerBookmark),
            onPressed: onBookmark,
            icon: Icon(
              bookmarked ? Icons.bookmark : Icons.bookmark_border,
              color: bookmarked ? context.colors.accent : ink,
            ),
          ),
          IconButton(
            tooltip: strings.t(L.readerReadingMode),
            onPressed: onReadingMode,
            icon: Icon(
              readingMode
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
              color: ink,
            ),
          ),
          IconButton(
            tooltip: strings.t(L.readerOutline),
            onPressed: onOutline,
            icon: Icon(Icons.list_alt, color: ink),
          ),
        ],
      ),
    );
  }
}

class _PageBar extends StatelessWidget {
  const _PageBar({
    required this.page,
    required this.pages,
    required this.isArabic,
    required this.onChanged,
    required this.ink,
  });

  final int page;
  final int pages;
  final bool isArabic;
  final ValueChanged<int> onChanged;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final label = Theme.of(
      context,
    ).textTheme.labelSmall?.copyWith(color: ink.withValues(alpha: 0.6));
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.m),
      child: Row(
        children: [
          Text(Numerals.count(page, isArabic: isArabic), style: label),
          Expanded(
            child: Slider(
              value: page.toDouble().clamp(1, pages.toDouble()),
              min: 1,
              max: pages.toDouble(),
              onChanged: (value) => onChanged(value.round()),
            ),
          ),
          Text(Numerals.count(pages, isArabic: isArabic), style: label),
        ],
      ),
    );
  }
}

/// The contents drawer. A scanned book has no digital outline, so the drawer
/// explains that and keeps the page list, instead of showing an empty list.
class _OutlineDrawer extends StatelessWidget {
  const _OutlineDrawer({
    required this.book,
    required this.page,
    required this.onPick,
  });

  final Book book;
  final int page;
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
            if (!book.hasText)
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
              child: ListView.builder(
                itemCount: book.pages,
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
        ),
      ),
    );
  }
}
