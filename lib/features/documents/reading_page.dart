import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:pdfrx/pdfrx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/format/numerals.dart';
import '../../core/errors/guard.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/l10n/screens_strings.dart';
import '../common/toast.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../design/design.dart';
import '../../domain/models/book.dart';
import '../common/page_scaffold.dart';
import 'reader_page.dart';

/// The reading library: the PDFs the user added from their own device.
///
/// Nothing is bundled and nothing is downloaded from a link. A book whose file
/// has gone missing stays in the list and says so, because the user chose it
/// and it should not vanish without a word.
class ReadingPage extends ConsumerStatefulWidget {
  const ReadingPage({super.key, this.embedded = false});

  /// Inside the documents section the tab already says "القراءة", so the page
  /// keeps the source line and drops the repeated title.
  final bool embedded;

  @override
  ConsumerState<ReadingPage> createState() => _ReadingPageState();
}

class _ReadingPageState extends ConsumerState<ReadingPage> {
  /// A 1224-page book takes a moment to open and render a cover, so the screen
  /// says it is working instead of looking frozen.
  bool _adding = false;

  Future<void> _addFromDevice(BuildContext context, WidgetRef ref) async {
    final strings = context.strings;
    final files = await guardValue<List<PlatformFile>>(
      () => FilePicker.pickFiles(
        dialogTitle: strings.t(L.bookAddFromDevice),
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      ),
      onFailure: () {
        if (mounted) showToast(context, strings.t(S.actionFailed));
      },
    );
    if (files == null || files.isEmpty) return;
    final repository = ref.read(bookRepositoryProvider);
    setState(() => _adding = true);
    try {
      for (final file in files) {
        final path = file.path;
        if (path == null) continue;
        // The picker hands back a copy inside the app cache, and Android clears
        // that cache whenever it likes. The book is copied into the app's own
        // storage first, so it is still there next week.
        final support = await getApplicationSupportDirectory();
        final books = Directory('${support.path}/books');
        if (!books.existsSync()) books.createSync(recursive: true);
        final stored = File(
          '${books.path}/book-${DateTime.now().microsecondsSinceEpoch}.pdf',
        );
        var sizeBytes = file.lengthSync() ?? 0;
        try {
          await File(path).copy(stored.path);
          sizeBytes = stored.lengthSync();
        } catch (_) {
          // Without the copy the book would live in the cache and disappear, so
          // it is not added at all: the user is told, instead of getting a book
          // that looks fine and is gone tomorrow.
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(strings.t(L.bookCopyFailed))),
            );
          }
          continue;
        }
        final storedPath = stored.path;

        // The file itself answers three questions the library needs: how many
        // pages it has, what its first page looks like, and whether it can be
        // drawn at all. A file that cannot be opened is still added — the user
        // picked it — but without a page count or a cover.
        var pages = 0;
        String? cover;
        try {
          final document = await PdfDocument.openFile(storedPath);
          pages = document.pages.length;
          final page = document.pages.first;
          final image = await page.render(
            width: (page.width * 0.35).round(),
            height: (page.height * 0.35).round(),
          );
          if (image != null) {
            // The engine hands back raw pixels, so the PNG is written here: the
            // cover is a file on the device like the book itself.
            final encoded = await _pngFromBgra(
              image.pixels,
              image.width,
              image.height,
            );
            image.dispose();
            if (encoded != null) {
              final directory = await getApplicationSupportDirectory();
              final coverFile = File(
                '${directory.path}/book-cover-'
                '${DateTime.now().microsecondsSinceEpoch}.png',
              );
              await coverFile.writeAsBytes(encoded);
              cover = coverFile.path;
            }
          }
          await document.dispose();
        } catch (_) {
          // Nothing to report here: the book is added without a page count and
          // the row shows a letter instead of a cover.
        }
        await repository.addFromDevice(
          path: storedPath,
          title: file.name.replaceAll(
            RegExp(r'\.pdf$', caseSensitive: false),
            '',
          ),
          sizeBytes: sizeBytes,
          pages: pages,
          coverPath: cover,
        );
      }
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
    final strings = context.strings;
    final books = ref.watch(booksProvider).value ?? const <Book>[];
    final addButton = AppButton(
      label: strings.t(L.bookAddFromDevice),
      icon: Icons.add,
      size: AppButtonSize.sm,
      onPressed: () => _addFromDevice(context, ref),
    );

    final body = books.isEmpty
        ? Center(
            child: AppEmptyState(
              icon: Icons.menu_book_outlined,
              title: strings.t(L.booksEmpty),
              message: strings.t(L.booksEmptyHint),
              actionLabel: strings.t(L.bookAddFromDevice),
              onAction: () => _addFromDevice(context, ref),
            ),
          )
        : ListView.separated(
            padding: EdgeInsets.fromLTRB(
              Layout.screen,
              0,
              Layout.screen,
              MediaQuery.paddingOf(context).bottom + 112,
            ),
            itemCount: books.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: Space.s),
            itemBuilder: (context, index) {
              if (index == 0) return _Summary(books: books);
              return _BookRow(book: books[index - 1]);
            },
          );

    if (widget.embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: Layout.screen,
              end: Layout.screen,
            ),
            // A Wrap, not a Row: the sentence and the button are two blocks
            // that share a line while they fit and take one each when they do
            // not. Montserrat sets wider than the face this row was drawn for,
            // and the button was pushed 62 points off the edge.
            child: Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  strings.t(L.bookLibrarySource),
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: context.colors.textSecondary),
                ),
                addButton,
              ],
            ),
          ),
          if (_adding)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: Layout.screen,
                end: Layout.screen,
                top: Space.s,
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
                    strings.t(L.bookAdding),
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: context.colors.textSecondary),
                  ),
                ],
              ),
            ),
          const SizedBox(height: Space.m),
          Expanded(child: body),
        ],
      );
    }

    return PageScaffold(
      title: strings.t(L.readingTab),
      subtitle: strings.t(L.bookLibrarySource),
      actions: [addButton],
      child: body,
    );
  }
}

/// What the library holds in total. Every figure is counted from the books.
class _Summary extends StatelessWidget {
  const _Summary({required this.books});

  final List<Book> books;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final isArabic = strings.isArabic;
    final pages = books.fold<int>(0, (sum, book) => sum + book.pages);
    final onDevice = books.where((book) => !book.fileMissing).length;
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: AppKeyValue(
              label: strings.t(L.bookPagesUnit),
              value: Numerals.count(pages, isArabic: isArabic),
            ),
          ),
          Expanded(
            child: AppKeyValue(
              label: strings.t(L.bookOnDevice),
              value: Numerals.count(onDevice, isArabic: isArabic),
            ),
          ),
          Expanded(
            child: AppKeyValue(
              label: strings.t(L.bookFileMissing),
              value: Numerals.count(
                books.length - onDevice,
                isArabic: isArabic,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookRow extends ConsumerWidget {
  const _BookRow({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final c = context.colors;
    final isArabic = strings.isArabic;
    final repository = ref.read(bookRepositoryProvider);

    return AppCard(
      padding: const EdgeInsets.all(Space.m),
      // A book whose file is gone cannot be read, so the row only opens the
      // reader when the file is still on the device.
      onTap: book.fileMissing
          ? null
          : () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => ReaderPage(book: book)),
            ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // No cover image is read yet and an invented one would be a lie, so
          // the placeholder carries the title's first letter.
          ClipRRect(
            borderRadius: const BorderRadius.all(Radii.card),
            child: SizedBox(
              width: 52,
              height: 72,
              child:
                  book.coverPath != null && File(book.coverPath!).existsSync()
                  // The first page as it is in the file: a real cover, made
                  // when the book was added.
                  ? Image.file(File(book.coverPath!), fit: BoxFit.cover)
                  : Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.surfaceAlt,
                        border: Border.all(color: c.border),
                        borderRadius: const BorderRadius.all(Radii.card),
                      ),
                      child: Text(
                        book.coverLetter,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: c.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (book.author.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    book.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  Numerals.of(
                    [
                      if (book.pages > 0)
                        '${book.pages} ${strings.t(L.bookPagesUnit)}',
                      bookSize(book.sizeBytes),
                    ].join(' · '),
                    isArabic: isArabic,
                  ),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: Space.s),
                if (book.fileMissing) ...[
                  Text(
                    strings.t(L.bookFileMissingWhy),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: c.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      AppBadge(label: strings.t(L.bookFileMissing)),
                      const Spacer(),
                      IconButton(
                        tooltip: strings.t(L.bookRemove),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: () => repository.remove(book.id),
                      ),
                    ],
                  ),
                ] else
                  Row(
                    children: [
                      Expanded(child: AppProgressBar(value: book.readFraction)),
                      const SizedBox(width: Space.s),
                      Text(
                        book.pages > 0
                            ? '${Numerals.count(book.lastPage, isArabic: isArabic)}'
                                  ' / ${Numerals.count(book.pages, isArabic: isArabic)}'
                            : Numerals.count(book.lastPage, isArabic: isArabic),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A file size the way a person reads it, from the file's own bytes.
String bookSize(int bytes) {
  if (bytes <= 0) return '';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  // One decimal: the user is deciding what to keep on their device, so 10.8 MB
  // must not read as 11 MB.
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

/// Encodes the engine's BGRA pixels as PNG, so a cover can be written to the
/// device as a file.
Future<Uint8List?> _pngFromBgra(Uint8List pixels, int width, int height) {
  final completer = Completer<Uint8List?>();
  ui.decodeImageFromPixels(pixels, width, height, ui.PixelFormat.bgra8888, (
    image,
  ) async {
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      completer.complete(data?.buffer.asUint8List());
    } catch (_) {
      image.dispose();
      completer.complete(null);
    }
  });
  return completer.future;
}
