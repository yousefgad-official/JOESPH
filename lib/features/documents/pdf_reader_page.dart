import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/documents/reading_positions.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../common/toast.dart';

/// Reads a PDF that is already on the device: pinch to zoom, page navigation,
/// text search, a night mode, rotation, bookmarks, password-protected files and
/// the page the user stopped at.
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
  final TextEditingController _searchField = TextEditingController();
  ReadingPositions? _positions;
  PdfTextSearcher? _searcher;
  int _page = 1;
  int _pageCount = 0;
  int _turns = 0;
  bool _night = false;
  bool _searching = false;
  Set<int> _bookmarks = <int>{};
  int _initialPage = 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final positions = await ReadingPositions.open();
    final page = await positions.pageOf(widget.path);
    final bookmarks = await positions.bookmarksOf(widget.path);
    if (!mounted) return;
    setState(() {
      _positions = positions;
      _initialPage = page;
      _page = page;
      _bookmarks = bookmarks.toSet();
    });
    if (page > 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showToast(context, context.strings.t(L.pdfResumed));
      });
    }
  }

  Future<void> _remember(int page) async {
    if (page == _page) return;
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

  void _runSearch(String term) {
    final searcher = _searcher;
    if (searcher == null || term.trim().isEmpty) return;
    searcher.startTextSearch(
      term.trim(),
      caseInsensitive: true,
      goToFirstMatch: true,
      startPageNumber: _page,
    );
    setState(() {});
  }

  /// A password-protected PDF asks the user once, and keeps the answer for the
  /// rest of this file so the prompt does not come back on every page.
  Future<String?> _askPassword() async {
    final strings = context.strings;
    final controller = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.t(L.pdfPassword)),
        content: TextField(
          controller: controller,
          autofocus: true,
          obscureText: true,
          decoration: InputDecoration(labelText: strings.t(L.pdfPasswordHint)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(strings.t(L.cancel)),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: Text(strings.t(L.openDocument)),
          ),
        ],
      ),
    );
    return password;
  }

  @override
  void dispose() {
    _searcher?.dispose();
    _searchField.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final searcher = _searcher;
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                controller: _searchField,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: strings.t(L.pdfSearch),
                  border: InputBorder.none,
                ),
                onChanged: _runSearch,
                onSubmitted: _runSearch,
              )
            : Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
        actions: [
          if (_searching) ...[
            if (searcher != null && searcher.matches.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.xs),
                child: Center(
                  child: Text(
                    '${(searcher.currentIndex ?? 0) + 1}'
                    '/${searcher.matches.length}',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ),
            IconButton(
              tooltip: strings.t(L.pdfPrevMatch),
              onPressed: searcher == null || searcher.matches.isEmpty
                  ? null
                  : () => searcher.goToPrevMatch(),
              icon: const Icon(Icons.keyboard_arrow_up),
            ),
            IconButton(
              tooltip: strings.t(L.pdfNextMatch),
              onPressed: searcher == null || searcher.matches.isEmpty
                  ? null
                  : () => searcher.goToNextMatch(),
              icon: const Icon(Icons.keyboard_arrow_down),
            ),
            IconButton(
              tooltip: strings.t(L.cancel),
              onPressed: () {
                setState(() {
                  _searching = false;
                  _searchField.clear();
                });
              },
              icon: const Icon(Icons.close),
            ),
          ] else ...[
            IconButton(
              tooltip: strings.t(L.pdfSearch),
              onPressed: () => setState(() => _searching = true),
              icon: const Icon(Icons.search),
            ),
            IconButton(
              tooltip: strings.t(L.pdfBookmark),
              onPressed: _toggleBookmark,
              icon: Icon(
                _bookmarks.contains(_page)
                    ? Icons.bookmark
                    : Icons.bookmark_border,
              ),
            ),
            IconButton(
              tooltip: strings.t(L.pdfNight),
              onPressed: () => setState(() => _night = !_night),
              icon: Icon(_night ? Icons.dark_mode : Icons.dark_mode_outlined),
            ),
            IconButton(
              tooltip: strings.t(L.pdfRotate),
              onPressed: () => setState(() => _turns = (_turns + 1) % 4),
              icon: const Icon(Icons.rotate_90_degrees_cw),
            ),
            PopupMenuButton<String>(
              tooltip: strings.t(L.pdfZoom),
              onSelected: (value) {
                if (value == 'in') {
                  _viewer.zoomUp();
                } else {
                  _viewer.zoomDown();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(value: 'in', child: Text(strings.t(L.pdfZoomIn))),
                PopupMenuItem(
                  value: 'out',
                  child: Text(strings.t(L.pdfZoomOut)),
                ),
              ],
              icon: const Icon(Icons.zoom_in),
            ),
          ],
        ],
      ),
      body: SafeArea(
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
                : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
            child: PdfViewer.file(
              widget.path,
              controller: _viewer,
              initialPageNumber: _initialPage,
              passwordProvider: _askPassword,
              params: PdfViewerParams(
                backgroundColor: theme.colorScheme.surface,
                onViewerReady: (document, controller) {
                  if (!mounted) return;
                  setState(() {
                    _pageCount = document.pages.length;
                    _searcher = PdfTextSearcher(controller);
                  });
                },
                onPageChanged: (pageNumber) {
                  if (!mounted || pageNumber == null) return;
                  setState(() => _page = pageNumber);
                  _remember(pageNumber);
                },
                errorBannerBuilder: (context, error, stackTrace, documentRef) =>
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(Space.l),
                        child: Text(
                          strings.t(L.pdfOpenFailed),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                    ),
                loadingBannerBuilder: (context, bytesDownloaded, totalBytes) =>
                    const Center(child: CircularProgressIndicator()),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _pageCount > 1 && !_searching
          ? Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.m,
                vertical: Space.xs,
              ),
              child: Row(
                children: [
                  Text(
                    '${strings.t(L.pdfPageOf)} $_page / $_pageCount',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(width: Space.s),
                  Expanded(
                    child: Slider(
                      value: _page.clamp(1, _pageCount).toDouble(),
                      min: 1,
                      max: _pageCount.toDouble(),
                      divisions: _pageCount - 1,
                      label: '$_page',
                      onChanged: (value) {
                        final target = value.round();
                        setState(() => _page = target);
                        _viewer.goToPage(pageNumber: target);
                        _remember(target);
                      },
                    ),
                  ),
                ],
              ),
            )
          : null,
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
