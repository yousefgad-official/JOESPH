import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfx/pdfx.dart';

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

/// The reader: the page itself, drawn from the file by pdfx, with the page
/// number, a bookmark, a reading mode and the contents drawer.
///
/// The page comes from the file the user added; nothing is invented. The
/// position and the bookmarks are kept by file path, so a book reopens where it
/// was left even after the app restarts.
class ReaderPage extends ConsumerStatefulWidget {
  const ReaderPage({super.key, required this.book, this.previewOnly = false});

  final Book book;

  /// Used by the capture tests: the PDF engine needs a device, so the capture
  /// draws the chrome with an empty page area instead of opening the file.
  final bool previewOnly;

  @override
  ConsumerState<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends ConsumerState<ReaderPage> {
  PdfControllerPinch? _controller;
  ReadingPositions? _positions;
  int _page = 1;
  int _pages = 0;
  bool _failed = false;
  bool _readingMode = false;
  Set<int> _bookmarks = <int>{};

  @override
  void initState() {
    super.initState();
    if (widget.previewOnly) {
      _pages = widget.book.pages;
      _page = widget.book.lastPage == 0 ? 1 : widget.book.lastPage;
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
      final document = PdfDocument.openFile(path);
      final controller = PdfControllerPinch(
        document: document,
        initialPage: page,
      );
      if (!mounted) {
        // The reader was popped while the document was opening: the controller
        // holds the open document, so it is closed here instead of leaking it.
        controller.dispose();
        return;
      }
      final count = (await document).pagesCount;
      if (!mounted) return;
      setState(() {
        _positions = positions;
        _controller = controller;
        _page = page;
        _pages = count;
        _bookmarks = bookmarks.toSet();
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _remember(int page) {
    final path = widget.book.filePath;
    if (path == null) return;
    _positions?.setPage(path, page);
  }

  void _goTo(int page) {
    final target = page.clamp(1, _pages == 0 ? 1 : _pages);
    _controller?.jumpToPage(target);
    setState(() => _page = target);
    _remember(target);
  }

  Future<void> _toggleBookmark() async {
    final path = widget.book.filePath;
    setState(() {
      if (!_bookmarks.add(_page)) _bookmarks.remove(_page);
    });
    if (path != null) await _positions?.toggleBookmark(path, _page);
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
                ink: ink,
                onBack: () => Navigator.of(context).maybePop(),
                onBookmark: _toggleBookmark,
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
                    child: _body(strings, theme, ink),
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

  Widget _body(AppStrings strings, ThemeData theme, Color ink) {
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
    final controller = _controller;
    if (controller == null) {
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
              child: _view(controller, strings),
            )
          : _view(controller, strings),
    );
  }

  Widget _view(PdfControllerPinch controller, AppStrings strings) =>
      PdfViewPinch(
        controller: controller,
        padding: Space.xs,
        onPageChanged: (page) {
          setState(() => _page = page);
          _remember(page);
        },
        builders: PdfViewPinchBuilders<DefaultBuilderOptions>(
          options: DefaultBuilderOptions(
            loaderSwitchDuration: const Duration(milliseconds: 200),
          ),
          documentLoaderBuilder: (_) =>
              const Center(child: CircularProgressIndicator()),
          pageLoaderBuilder: (_) =>
              const Center(child: CircularProgressIndicator()),
          errorBuilder: (_, error) => Center(
            child: Text(strings.t(L.readerFileFailed), textAlign: TextAlign.center),
          ),
        ),
      );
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
                  pages == 0
                      ? Numerals.count(page, isArabic: strings.isArabic)
                      : '${Numerals.count(page, isArabic: strings.isArabic)} / '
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
              color: bookmarked ? context.colors.accentInk : ink,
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
    ).textTheme.labelSmall?.copyWith(color: ink.withValues(alpha: _quietInk));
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

/// The contents drawer. A scanned book has no digital outline, so the drawer
/// explains that and keeps the page list, instead of showing an empty list.
class _OutlineDrawer extends StatelessWidget {
  const _OutlineDrawer({
    required this.book,
    required this.page,
    required this.pages,
    required this.bookmarks,
    required this.onPick,
  });

  final Book book;
  final int page;
  final int pages;
  final Set<int> bookmarks;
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
        ),
      ),
    );
  }
}
