import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import 'book_search_sheet.dart';

import '../../core/documents/reading_positions.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../design/design.dart';
import '../../domain/models/book.dart';

/// The page counter and the small notes are the same ink at reduced strength.
/// 70% is the lowest that clears 4.5:1 on the page: at 60% the counter read
/// 4.19 on cream, the preview note 4.41 on white and the page bar 4.19.
const double _quietInk = 0.7;

/// The reader: the page itself, drawn from the file by pdfrx, with the page
/// number, a bookmark, a reading mode, the contents drawer and a search inside
/// the book.
///
/// The page comes from the file the user added; nothing is invented. The
/// position and the bookmarks are kept by file path, so a book reopens where it
/// was left even after the app restarts. The contents drawer is filled from the
/// outline the file itself carries; a scanned book has none, so the drawer
/// falls back to the page list instead of showing an empty list. The search
/// reads the file's own text layer, so it is offered only when the file has
/// one, and it says so plainly when it does not.
class ReaderPage extends ConsumerStatefulWidget {
  const ReaderPage({
    super.key,
    required this.book,
    this.previewOnly = false,
    this.previewOutline = const <ReaderOutlineEntry>[],
  });

  final Book book;

  /// Used by the capture tests: the PDF engine needs a device, so the capture
  /// draws the chrome with an empty page area instead of opening the file.
  final bool previewOnly;

  /// Used by the capture tests: the outline the drawer draws in the capture.
  /// A real book's outline comes from the file itself.
  final List<ReaderOutlineEntry> previewOutline;

  @override
  ConsumerState<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends ConsumerState<ReaderPage> {
  final PdfViewerController _viewer = PdfViewerController();
  ReadingPositions? _positions;
  PdfDocument? _document;
  List<ReaderOutlineEntry> _outline = const <ReaderOutlineEntry>[];
  bool _outlineDone = false;
  int _page = 1;
  int _pages = 0;
  bool _failed = false;
  bool _ready = false;
  bool _searchable = false;
  bool _readingMode = false;
  Set<int> _bookmarks = <int>{};

  @override
  void initState() {
    super.initState();
    if (widget.previewOnly) {
      _pages = widget.book.pages;
      _page = widget.book.lastPage == 0 ? 1 : widget.book.lastPage;
      // The capture draws the chrome only: the search button is part of the
      // chrome, so it is drawn whether or not the fixture file has text.
      _searchable = true;
      _outline = widget.previewOutline;
      _outlineDone = true;
      return;
    }
    _load();
  }

  Future<void> _load() async {
    final path = widget.book.filePath;
    if (path == null || !File(path).existsSync()) {
      if (mounted) setState(() => _failed = true);
      return;
    }
    try {
      final positions = await ReadingPositions.open();
      final page = await positions.pageOf(path);
      final bookmarks = await positions.bookmarksOf(path);
      if (!mounted) return;
      setState(() {
        _positions = positions;
        _page = page;
        _bookmarks = bookmarks.toSet();
        _ready = true;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _remember(int page) {
    final path = widget.book.filePath;
    if (path == null) return;
    _positions?.setPage(path, page);
  }

  void _goTo(int page) {
    final target = page.clamp(1, _pages == 0 ? 1 : _pages);
    setState(() => _page = target);
    if (_viewer.isReady) {
      unawaited(_viewer.goToPage(pageNumber: target));
    }
    _remember(target);
  }

  Future<void> _toggleBookmark() async {
    final path = widget.book.filePath;
    setState(() {
      if (!_bookmarks.add(_page)) _bookmarks.remove(_page);
    });
    if (path != null) await _positions?.toggleBookmark(path, _page);
  }

  /// The document the viewer opened. The page count, the outline and whether
  /// the file carries a text layer all come from it, never from the record.
  Future<void> _onDocument(PdfDocument? document) async {
    if (document == null) return;
    _document = document;
    if (mounted) setState(() => _pages = document.pages.length);
    await _loadOutline(document);
    await _probeText(document);
  }

  Future<void> _loadOutline(PdfDocument document) async {
    var items = const <ReaderOutlineEntry>[];
    try {
      final nodes = await document.loadOutline();
      final collected = <ReaderOutlineEntry>[];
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
      items = collected;
    } catch (_) {
      // A damaged outline is not a damaged book: the drawer falls back to the
      // page list, which always works.
    }
    if (!mounted) return;
    setState(() {
      _outline = items;
      _outlineDone = true;
    });
  }

  /// A text layer is what the search reads. The first pages answer it: a book
  /// that carries text has it on the first page, and a scan never grows one.
  Future<void> _probeText(PdfDocument document) async {
    var found = false;
    final pages = document.pages.length;
    for (final number in <int>{1, 2, 3, if (pages > 10) pages ~/ 2}) {
      if (number < 1 || number > pages) continue;
      try {
        final text = await document.pages[number - 1].loadText();
        if ((text?.fullText ?? '').trim().length > 40) {
          found = true;
          break;
        }
      } catch (_) {
        // A page that cannot be read proves nothing either way; the next one
        // is asked instead.
      }
    }
    if (!mounted) return;
    setState(() => _searchable = found);
  }

  Future<void> _openSearch() async {
    final document = _document;
    if (document == null) return;
    final picked = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BookSearchSheet(
        total: _pages == 0 ? document.pages.length : _pages,
        loadPageText: (number) async {
          final text = await document.pages[number - 1].loadText();
          return text?.fullText ?? '';
        },
      ),
    );
    if (picked != null && mounted) _goTo(picked);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final c = context.colors;
    final isArabic = strings.isArabic;

    final pageColor = _readingMode ? const Color(0xFF1C1E25) : c.surface;
    final ink = _readingMode ? const Color(0xFFE8E2D4) : c.textPrimary;

    return Scaffold(
      backgroundColor: _readingMode ? const Color(0xFF14161B) : c.bg,
      endDrawer: _OutlineDrawer(
        book: widget.book,
        page: _page,
        pages: _pages,
        bookmarks: _bookmarks,
        outline: _outline,
        outlineDone: _outlineDone,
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
                pages: _pages,
                bookmarked: _bookmarks.contains(_page),
                readingMode: _readingMode,
                searchable: _searchable,
                ink: ink,
                onBack: () => Navigator.of(context).maybePop(),
                onBookmark: _toggleBookmark,
                onSearch: _openSearch,
                onReadingMode: () =>
                    setState(() => _readingMode = !_readingMode),
                onOutline: () => Scaffold.of(innerContext).openEndDrawer(),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.xs),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: pageColor,
                      borderRadius: BorderRadius.circular(Radii.md),
                      border: Border.all(color: c.border),
                    ),
                    child: _body(strings, theme, ink, pageColor),
                  ),
                ),
              ),
              _PageBar(
                page: _page,
                pages: _pages,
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

  Widget _body(
    AppStrings strings,
    ThemeData theme,
    Color ink,
    Color pageColor,
  ) {
    if (_failed) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(Space.xl),
          child: Text(
            strings.t(L.readerFileFailed),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: ink.withValues(alpha: 0.7),
              height: 1.6,
            ),
          ),
        ),
      );
    }
    if (widget.previewOnly) {
      return Center(
        child: Text(
          strings.t(L.readerPreview),
          style: theme.textTheme.bodySmall?.copyWith(
            color: ink.withValues(alpha: _quietInk),
          ),
        ),
      );
    }
    if (!_ready) {
      return const Center(child: CircularProgressIndicator());
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.md),
      child: _readingMode
          ? ColorFiltered(
              // A soft dark page, not pure black: a long read at night on a
              // black screen is harder on the eyes than a dimmed page.
              colorFilter: const ColorFilter.matrix(<double>[
                -1, 0, 0, 0, 235, //
                0, -1, 0, 0, 228, //
                0, 0, -1, 0, 214, //
                0, 0, 0, 1, 0, //
              ]),
              child: _view(strings, pageColor),
            )
          : _view(strings, pageColor),
    );
  }

  Widget _view(AppStrings strings, Color pageColor) => PdfViewer.file(
    widget.book.filePath!,
    controller: _viewer,
    initialPageNumber: _page,
    params: PdfViewerParams(
      backgroundColor: pageColor,
      onDocumentChanged: _onDocument,
      onPageChanged: (pageNumber) {
        if (pageNumber == null) return;
        setState(() => _page = pageNumber);
        _remember(pageNumber);
      },
      loadingBannerBuilder: (_, _, _) =>
          const Center(child: CircularProgressIndicator()),
      errorBannerBuilder: (_, _, _, _) => Center(
        child: Text(strings.t(L.readerFileFailed), textAlign: TextAlign.center),
      ),
    ),
  );
}

/// One line of the file's own outline, flattened for the drawer. Public so a
/// capture can draw the drawer with a sample book.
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

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.page,
    required this.pages,
    required this.bookmarked,
    required this.readingMode,
    required this.searchable,
    required this.ink,
    required this.onBack,
    required this.onBookmark,
    required this.onSearch,
    required this.onReadingMode,
    required this.onOutline,
  });

  final String title;
  final int page;
  final int pages;
  final bool bookmarked;
  final bool readingMode;
  final bool searchable;
  final Color ink;
  final VoidCallback onBack;
  final VoidCallback onBookmark;
  final VoidCallback onSearch;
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
                  style: theme.textTheme.titleSmall?.copyWith(color: ink),
                ),
                Text(
                  '${Numerals.count(page, isArabic: strings.isArabic)} '
                  '${strings.t(L.readerOf)} '
                  '${Numerals.count(pages, isArabic: strings.isArabic)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: ink.withValues(alpha: _quietInk),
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
              color: ink,
            ),
          ),
          if (searchable)
            IconButton(
              tooltip: strings.t(L.readerSearch),
              onPressed: onSearch,
              icon: Icon(Icons.search, color: ink),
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
    final label = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: ink.withValues(alpha: _quietInk));
    if (pages <= 1) return const SizedBox(height: Space.l);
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

/// The contents drawer: the file's own outline when it has one, and the page
/// list when it does not. A scanned book has no digital outline, so the drawer
/// says that and keeps the page list, instead of showing an empty list.
class _OutlineDrawer extends StatelessWidget {
  const _OutlineDrawer({
    required this.book,
    required this.page,
    required this.pages,
    required this.bookmarks,
    required this.outline,
    required this.outlineDone,
    required this.onPick,
  });

  final Book book;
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
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: c.textSecondary),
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
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: c.textSecondary),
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
