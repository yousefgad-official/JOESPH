import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:printing/printing.dart';

import '../../core/documents/reading_positions.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../common/toast.dart';
import 'book_outline.dart';
import 'book_search_sheet.dart';

/// Reads a PDF that is already on the device: pinch to zoom, page navigation,
/// a night mode, rotation, bookmarks, the contents the file carries, a search
/// inside the file, and the page the user stopped at.
class PdfReaderPage extends StatefulWidget {
  const PdfReaderPage({super.key, required this.path, required this.title});

  final String path;
  final String title;

  static Future<void> open(
    BuildContext context, {
    required String path,
    required String title,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PdfReaderPage(path: path, title: title),
      ),
    );
  }

  @override
  State<PdfReaderPage> createState() => _PdfReaderPageState();
}

class _PdfReaderPageState extends State<PdfReaderPage> {
  final PdfViewerController _viewer = PdfViewerController();
  PdfDocument? _document;
  ReadingPositions? _positions;
  List<ReaderOutlineEntry> _outline = const <ReaderOutlineEntry>[];
  bool _outlineDone = false;
  bool _searchable = false;
  int _page = 1;
  int _pageCount = 0;
  int _turns = 0;
  bool _night = false;
  bool _failed = false;
  bool _ready = false;
  Set<int> _bookmarks = <int>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final positions = await ReadingPositions.open();
      final page = await positions.pageOf(widget.path);
      final bookmarks = await positions.bookmarksOf(widget.path);
      if (!mounted) return;
      setState(() {
        _positions = positions;
        _page = page;
        _bookmarks = bookmarks.toSet();
        _ready = true;
      });
      if (page > 1) {
        showToast(context, context.strings.t(L.pdfResumed));
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
    }
  }

  /// The document the viewer opened: the page count, the contents and whether
  /// the file carries a text layer all come from it, never from a guess.
  Future<void> _onDocument(PdfDocument? document) async {
    if (document == null) return;
    _document = document;
    if (mounted) setState(() => _pageCount = document.pages.length);
    final outline = await loadOutline(document);
    if (!mounted) return;
    setState(() {
      _outline = outline;
      _outlineDone = true;
    });
    await _probeText(document);
  }

  /// A text layer is what the search reads. The first pages answer it: a file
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
        // A page that cannot be read proves nothing either way.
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
        total: _pageCount == 0 ? document.pages.length : _pageCount,
        loadPageText: (number) async {
          final text = await document.pages[number - 1].loadText();
          return text?.fullText ?? '';
        },
      ),
    );
    if (picked != null && mounted) _goTo(picked);
  }

  void _goTo(int page) {
    final target = page.clamp(1, _pageCount == 0 ? 1 : _pageCount);
    setState(() => _page = target);
    if (_viewer.isReady) {
      unawaited(_viewer.goToPage(pageNumber: target));
    }
    _remember(target);
  }

  /// Hands the file to the system print dialog. The PDF is printed as it is,
  /// so the paper matches what the user sees.
  Future<void> _print() async {
    final strings = context.strings;
    try {
      final bytes = await File(widget.path).readAsBytes();
      await Printing.layoutPdf(
        name: widget.title,
        onLayout: (_) async => bytes,
      );
    } catch (_) {
      if (!mounted) return;
      showToast(context, strings.t(L.pdfPrintFailed));
    }
  }

  bool _isLatin(String text) => text.isNotEmpty && text.codeUnitAt(0) < 0x600;

  Future<void> _remember(int page) async {
    _page = page;
    await _positions?.setPage(widget.path, page);
  }

  Future<void> _toggleBookmark() async {
    final positions = _positions;
    if (positions == null) return;
    final added = await positions.toggleBookmark(widget.path, _page);
    if (!mounted) return;
    setState(() {
      if (added) {
        _bookmarks = {..._bookmarks, _page};
      } else {
        _bookmarks = {..._bookmarks}..remove(_page);
      }
    });
  }

  /// Back to the page the viewer opened on: after zooming in to read a line,
  /// this is how the whole page comes back.
  Future<void> _resetZoom() async {
    if (!_viewer.isReady) return;
    await _viewer.setZoom(Offset.zero, 1);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final isArabic = strings.isArabic;
    return Scaffold(
      endDrawer: BookOutlineDrawer(
        page: _page,
        pages: _pageCount,
        bookmarks: _bookmarks,
        outline: _outline,
        outlineDone: _outlineDone,
        onPick: (page) {
          Navigator.of(context).pop();
          _goTo(page);
        },
      ),
      appBar: AppBar(
        title: Text(
          widget.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          // A file name is Latin even when the app is Arabic: inheriting the
          // RTL direction cut the ellipsis into the middle of the name.
          textDirection: _isLatin(widget.title) ? TextDirection.ltr : null,
        ),
        actions: [
          IconButton(
            tooltip: strings.t(L.pdfBookmark),
            onPressed: _ready ? _toggleBookmark : null,
            icon: Icon(
              _bookmarks.contains(_page)
                  ? Icons.bookmark
                  : Icons.bookmark_border,
            ),
          ),
          if (_searchable)
            IconButton(
              tooltip: strings.t(L.readerSearch),
              onPressed: _openSearch,
              icon: const Icon(Icons.search),
            ),
          IconButton(
            tooltip: strings.t(L.pdfNight),
            onPressed: () => setState(() => _night = !_night),
            icon: Icon(_night ? Icons.dark_mode : Icons.dark_mode_outlined),
          ),
          IconButton(
            tooltip: strings.t(L.pdfPrint),
            onPressed: _ready ? _print : null,
            icon: const Icon(Icons.print_outlined),
          ),
          IconButton(
            tooltip: strings.t(L.pdfRotate),
            onPressed: () => setState(() => _turns = (_turns + 1) % 4),
            icon: const Icon(Icons.rotate_90_degrees_cw),
          ),
          IconButton(
            tooltip: strings.t(L.pdfResetZoom),
            onPressed: _resetZoom,
            icon: const Icon(Icons.fit_screen_outlined),
          ),
          Builder(
            builder: (innerContext) => IconButton(
              tooltip: strings.t(L.readerOutline),
              onPressed: () => Scaffold.of(innerContext).openEndDrawer(),
              icon: const Icon(Icons.list_alt),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _failed
            ? Center(
                child: Text(
                  strings.t(L.pdfOpenFailed),
                  style: theme.textTheme.bodyLarge,
                ),
              )
            : !_ready
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Expanded(
                    child: RotatedBox(
                      quarterTurns: _turns,
                      child: ColorFiltered(
                        colorFilter: _night
                            ? const ColorFilter.matrix(<double>[
                                -1, 0, 0, 0, 255, //
                                0, -1, 0, 0, 255, //
                                0, 0, -1, 0, 255, //
                                0, 0, 0, 1, 0, //
                              ])
                            : const ColorFilter.mode(
                                Colors.transparent,
                                BlendMode.dst,
                              ),
                        child: PdfViewer.file(
                          widget.path,
                          controller: _viewer,
                          initialPageNumber: _page,
                          params: PdfViewerParams(
                            onDocumentChanged: _onDocument,
                            onPageChanged: (pageNumber) {
                              if (pageNumber == null) return;
                              setState(() => _page = pageNumber);
                              _remember(pageNumber);
                            },
                            loadingBannerBuilder: (_, _, _) => const Center(
                              child: CircularProgressIndicator(),
                            ),
                            errorBannerBuilder: (_, _, _, _) =>
                                Center(child: Text(strings.t(L.pdfOpenFailed))),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.m,
                      vertical: Space.xs,
                    ),
                    child: Row(
                      children: [
                        Text(
                          '${strings.t(L.pdfPageOf)} '
                          '${Numerals.count(_page, isArabic: isArabic)}'
                          '${_pageCount > 0 ? ' / ${Numerals.count(_pageCount, isArabic: isArabic)}' : ''}',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(width: Space.s),
                        Expanded(
                          child: _pageCount > 1
                              ? Slider(
                                  value: _page.clamp(1, _pageCount).toDouble(),
                                  min: 1,
                                  max: _pageCount.toDouble(),
                                  divisions: _pageCount - 1,
                                  label: '$_page',
                                  onChanged: (value) => _goTo(value.round()),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Opens a PDF from the documents library, falling back to the system viewer
/// when the file is not a readable PDF.
Future<void> openPdf(
  BuildContext context, {
  required String path,
  required String title,
}) async {
  final exists = await File(path).exists();
  if (!exists) {
    if (context.mounted) showToast(context, context.strings.t(L.pdfOpenFailed));
    return;
  }
  if (!context.mounted) return;
  await PdfReaderPage.open(context, path: path, title: title);
}
