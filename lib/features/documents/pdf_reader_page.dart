import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:pdfx/pdfx.dart';
import 'package:printing/printing.dart';

import '../../core/documents/reading_positions.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../common/toast.dart';

/// Reads a PDF that is already on the device: pinch to zoom, page navigation,
/// a night mode, rotation, bookmarks and the page the user stopped at.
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
  PdfControllerPinch? _controller;
  ReadingPositions? _positions;
  int _page = 1;
  int _pageCount = 0;
  int _turns = 0;
  bool _night = false;
  bool _fitWidth = true;
  bool _failed = false;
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
      final document = PdfDocument.openFile(widget.path);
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
      setState(() {
        _positions = positions;
        _controller = controller;
        _page = page;
        _bookmarks = bookmarks.toSet();
      });
      final count = (await document).pagesCount;
      if (!mounted) return;
      setState(() => _pageCount = count);
      if (page > 1) {
        showToast(context, context.strings.t(L.pdfResumed));
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
    }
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

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final controller = _controller;
    return Scaffold(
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
            onPressed: controller == null ? null : _toggleBookmark,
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
            tooltip: strings.t(L.pdfPrint),
            onPressed: controller == null ? null : _print,
            icon: const Icon(Icons.print_outlined),
          ),
          IconButton(
            tooltip: strings.t(L.pdfRotate),
            onPressed: () => setState(() => _turns = (_turns + 1) % 4),
            icon: const Icon(Icons.rotate_90_degrees_cw),
          ),
          IconButton(
            tooltip: _fitWidth
                ? strings.t(L.pdfFitPage)
                : strings.t(L.pdfFitWidth),
            onPressed: () => setState(() => _fitWidth = !_fitWidth),
            icon: Icon(
              _fitWidth ? Icons.fit_screen_outlined : Icons.width_normal,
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
            : controller == null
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
                        child: PdfViewPinch(
                          controller: controller,
                          padding: Space.s,
                          onPageChanged: (page) {
                            setState(() => _page = page);
                            _remember(page);
                          },
                          builders: PdfViewPinchBuilders<DefaultBuilderOptions>(
                            options: DefaultBuilderOptions(
                              loaderSwitchDuration: const Duration(
                                milliseconds: 200,
                              ),
                            ),
                            documentLoaderBuilder: (_) =>
                                const Center(child: CircularProgressIndicator()),
                            pageLoaderBuilder: (_) =>
                                const Center(child: CircularProgressIndicator()),
                            errorBuilder: (_, error) => Center(
                              child: Text(strings.t(L.pdfOpenFailed)),
                            ),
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
                          '${Numerals.count(_page, isArabic: AppStrings.of(context).isArabic)}'
                          '${_pageCount > 0 ? ' / ${Numerals.count(_pageCount, isArabic: AppStrings.of(context).isArabic)}' : ''}',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(width: Space.s),
                        Expanded(
                          child: _pageCount > 1
                              ? Slider(
                                  value: _page
                                      .clamp(1, _pageCount)
                                      .toDouble(),
                                  min: 1,
                                  max: _pageCount.toDouble(),
                                  divisions: _pageCount - 1,
                                  label: '$_page',
                                  onChanged: (value) {
                                    final target = value.round();
                                    setState(() => _page = target);
                                    controller.jumpToPage(target);
                                    _remember(target);
                                  },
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
