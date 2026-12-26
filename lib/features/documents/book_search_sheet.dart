import 'package:material_ui/material_ui.dart';

import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';

/// A book is not scanned page by page for a search: the scan stops at this
/// many hits, which is far more than a reader scrolls through to find a line.
const int maxSearchHits = 200;

/// Reads the text of one page of the book. The reader passes the file's own
/// text layer; a test passes whatever it needs.
typedef PageTextLoader = Future<String> Function(int pageNumber);

/// One line of the search result: the page it is on and the words around it.
class BookSearchHit {
  const BookSearchHit({required this.page, required this.snippet});

  final int page;
  final String snippet;
}

/// The result of scanning the whole book for one word.
class BookSearchResult {
  const BookSearchResult({
    required this.hits,
    required this.textPages,
    required this.scanned,
    required this.capped,
  });

  final List<BookSearchHit> hits;

  /// How many pages carried text at all. Zero means the book is a scan, and
  /// the sheet says so instead of claiming the word is not in the book.
  final int textPages;

  final int scanned;

  /// The scan stopped at [maxSearchHits] instead of reaching the last page.
  final bool capped;
}

/// Arabic is written with and without the marks, and the same word is spelled
/// with a different alef or a final ya: the search ignores all of that, so a
/// word typed plainly still finds the page.
String flattenForSearch(String input) => _flatten(input).text;

/// The flattened text plus, for every character kept, where it came from in the
/// original. The snippet is cut from the original, so the reader sees the
/// book's own words with their marks instead of the stripped search form.
class _FlatText {
  const _FlatText(this.text, this.from);

  final String text;
  final List<int> from;
}

_FlatText _flatten(String input) {
  final buffer = StringBuffer();
  final from = <int>[];
  var index = 0;
  for (final rune in input.runes) {
    final at = index;
    index += String.fromCharCode(rune).length;
    if ((rune >= 0x064B && rune <= 0x0652) ||
        rune == 0x0670 ||
        (rune >= 0x06D6 && rune <= 0x06ED) ||
        rune == 0x0640) {
      continue;
    }
    switch (rune) {
      case 0x0622:
      case 0x0623:
      case 0x0625:
        buffer.write('ا');
        from.add(at);
      case 0x0649:
        buffer.write('ي');
        from.add(at);
      case 0x0629:
        buffer.write('ه');
        from.add(at);
      default:
        buffer.write(String.fromCharCode(rune).toLowerCase());
        from.add(at);
    }
  }
  final text = buffer.toString();
  // Whitespace is collapsed, which shifts the positions: the map is rebuilt
  // against the collapsed text so every kept character still points home.
  final kept = <int>[];
  final collapsed = StringBuffer();
  var space = false;
  for (var i = 0; i < text.length; i++) {
    final char = text[i];
    if (char.trim().isEmpty) {
      if (!space && collapsed.isNotEmpty) {
        collapsed.write(' ');
        kept.add(from[i]);
      }
      space = true;
      continue;
    }
    space = false;
    collapsed.write(char);
    kept.add(from[i]);
  }
  return _FlatText(collapsed.toString(), kept);
}

/// The words around the hit, with an ellipsis on the side that was cut.
String _snippetOf(String text, int at, int end) {
  const int before = 40;
  const int after = 60;
  final start = (at - before).clamp(0, text.length);
  final stop = (end + after).clamp(0, text.length);
  final core = text
      .substring(start, stop)
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return '${start > 0 ? '… ' : ''}$core${stop < text.length ? ' …' : ''}';
}

/// Scans the book for [query] and reports where it appears.
///
/// [onProgress] is called as pages are read, so the sheet can show how far the
/// scan has gone instead of a spinner that says nothing. Returning `false`
/// from it stops the scan, which is how a newer search cancels an older one.
Future<BookSearchResult> searchBook({
  required int total,
  required PageTextLoader loadPageText,
  required String query,
  bool Function(int scanned, int hits)? onProgress,
}) async {
  final needle = flattenForSearch(query.trim());
  if (needle.isEmpty) {
    return const BookSearchResult(
      hits: <BookSearchHit>[],
      textPages: 0,
      scanned: 0,
      capped: false,
    );
  }
  final hits = <BookSearchHit>[];
  var textPages = 0;
  var scanned = 0;
  var capped = false;
  for (var number = 1; number <= total; number++) {
    String raw;
    try {
      raw = await loadPageText(number);
    } catch (_) {
      // A page that cannot be read is not a hit, and it does not stop the
      // rest of the book from being searched.
      raw = '';
    }
    final flat = _flatten(raw);
    if (flat.text.trim().isNotEmpty) textPages++;
    final at = flat.text.indexOf(needle);
    if (at >= 0) {
      final start = flat.from[at];
      final end = flat.from[at + needle.length - 1] + 1;
      hits.add(
        BookSearchHit(page: number, snippet: _snippetOf(raw, start, end)),
      );
    }
    scanned = number;
    if (onProgress != null) {
      if (!onProgress(scanned, hits.length)) {
        return BookSearchResult(
          hits: hits,
          textPages: textPages,
          scanned: scanned,
          capped: false,
        );
      }
    }
    if (hits.length >= maxSearchHits) {
      capped = true;
      break;
    }
  }
  return BookSearchResult(
    hits: hits,
    textPages: textPages,
    scanned: scanned,
    capped: capped,
  );
}

/// A search inside the book: the file's own text layer is read page by page,
/// the hits are listed with their page, and picking one jumps there.
class BookSearchSheet extends StatefulWidget {
  const BookSearchSheet({
    super.key,
    required this.total,
    required this.loadPageText,
    this.autofocus = true,
  });

  final int total;
  final PageTextLoader loadPageText;
  final bool autofocus;

  @override
  State<BookSearchSheet> createState() => _BookSearchSheetState();
}

class _BookSearchSheetState extends State<BookSearchSheet> {
  final TextEditingController _field = TextEditingController();
  List<BookSearchHit> _hits = const <BookSearchHit>[];
  bool _scanning = false;
  int _scanned = 0;
  bool _capped = false;
  String? _note;

  /// A newer search makes an older scan stop instead of writing its hits.
  int _generation = 0;

  @override
  void dispose() {
    _generation++;
    _field.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _field.text.trim();
    if (query.isEmpty) return;
    final generation = ++_generation;
    setState(() {
      _scanning = true;
      _hits = const <BookSearchHit>[];
      _scanned = 0;
      _capped = false;
      _note = null;
    });
    final result = await searchBook(
      total: widget.total,
      loadPageText: widget.loadPageText,
      query: query,
      onProgress: (scanned, hits) {
        if (!mounted || generation != _generation) return false;
        if (scanned % 8 == 0 || scanned == widget.total) {
          setState(() => _scanned = scanned);
        }
        return true;
      },
    );
    if (!mounted || generation != _generation) return;
    setState(() {
      _scanning = false;
      _hits = result.hits;
      _scanned = result.scanned;
      _capped = result.capped;
      _note = result.textPages == 0
          ? L.readerSearchNoText
          : (result.hits.isEmpty ? L.readerSearchNoResults : null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final c = context.colors;
    final isArabic = strings.isArabic;
    final quiet = theme.textTheme.bodySmall?.copyWith(color: c.textSecondary);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.92,
        builder: (context, scrollController) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.l, Space.m, Space.l, 0),
              child: Text(
                strings.t(L.readerSearch),
                style: theme.textTheme.titleMedium,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, 0),
              child: TextField(
                controller: _field,
                autofocus: widget.autofocus,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  hintText: strings.t(L.readerSearchHint),
                  suffixIcon: IconButton(
                    tooltip: strings.t(L.readerSearchGo),
                    onPressed: _search,
                    icon: const Icon(Icons.search),
                  ),
                ),
              ),
            ),
            if (_scanning)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.l,
                  Space.m,
                  Space.l,
                  0,
                ),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: Space.s),
                    Text(
                      '${strings.t(L.readerSearchScanning)} '
                      '${Numerals.count(_scanned, isArabic: isArabic)} '
                      '${strings.t(L.readerOf)} '
                      '${Numerals.count(widget.total, isArabic: isArabic)}',
                      style: quiet,
                    ),
                  ],
                ),
              ),
            if (_note != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.l,
                  Space.m,
                  Space.l,
                  0,
                ),
                child: Text(strings.t(_note!), style: quiet),
              ),
            if (!_scanning && _hits.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.l,
                  Space.m,
                  Space.l,
                  0,
                ),
                child: Text(
                  '${strings.t(L.readerSearchHits)} '
                  '${Numerals.count(_hits.length, isArabic: isArabic)}'
                  '${_capped ? ' ${strings.t(L.readerSearchMore)}' : ''}',
                  style: quiet,
                ),
              ),
            const SizedBox(height: Space.s),
            Expanded(
              child: _hits.isEmpty
                  ? const SizedBox.shrink()
                  : ListView.builder(
                      controller: scrollController,
                      itemCount: _hits.length,
                      itemBuilder: (context, index) {
                        final hit = _hits[index];
                        return ListTile(
                          dense: true,
                          leading: Text(
                            Numerals.count(hit.page, isArabic: isArabic),
                            style: theme.textTheme.labelMedium,
                          ),
                          title: Text(
                            hit.snippet,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                          onTap: () => Navigator.of(context).pop(hit.page),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
