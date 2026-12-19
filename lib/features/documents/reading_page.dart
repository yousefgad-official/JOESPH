import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../../design/design.dart';
import '../../domain/models/book.dart';
import '../common/page_scaffold.dart';
import 'reader_page.dart';

/// The reading library: the books the user downloads, and what state each one
/// is in. A book never opens from here until its file is on the device.
class ReadingPage extends ConsumerWidget {
  const ReadingPage({super.key, this.embedded = false});

  /// Inside the documents section the tab already says "القراءة", so the page
  /// keeps the source line and drops the repeated title.
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final books = ref.watch(booksProvider).value ?? const <Book>[];

    final body = books.isEmpty
        ? Center(
            child: AppEmptyState(
              icon: Icons.menu_book_outlined,
              title: strings.t(L.booksEmpty),
              message: strings.t(L.booksEmptyHint),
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

    if (embedded) {
      // The section's tab already says "القراءة"; only the source line is kept,
      // so the screen does not repeat the word twice.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: Layout.screen,
              end: Layout.screen,
              bottom: Space.m,
            ),
            child: Text(
              strings.t(L.bookLibrarySource),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
          ),
          Expanded(child: body),
        ],
      );
    }

    return PageScaffold(
      title: strings.t(L.readingTab),
      subtitle: strings.t(L.bookLibrarySource),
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
    final onDevice = books.where((book) => book.downloaded).length;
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
              label: strings.t(L.bookDownloaded),
              value: Numerals.count(onDevice, isArabic: isArabic),
            ),
          ),
          Expanded(
            child: AppKeyValue(
              label: strings.t(L.bookNotDownloaded),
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
      // A book that is not on the device cannot be read, so the row only opens
      // the reader once the file is there.
      onTap: book.downloaded
          ? () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => ReaderPage(book: book)),
            )
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // No cover exists before the download and an invented one would be a
          // lie, so the placeholder carries the title's first letter.
          Container(
            width: 52,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.surfaceAlt,
              borderRadius: const BorderRadius.all(Radii.card),
              border: Border.all(color: c.border),
            ),
            child: Text(
              book.coverLetter,
              style: theme.textTheme.titleLarge?.copyWith(
                color: c.textSecondary,
                fontWeight: FontWeight.w700,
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
                const SizedBox(height: 2),
                Text(
                  book.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  Numerals.of(
                    '${book.pages} ${strings.t(L.bookPagesUnit)} · '
                    '${bookSize(book.sizeBytes)}',
                    isArabic: isArabic,
                  ),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: Space.s),
                if (book.downloading)
                  Row(
                    children: [
                      Expanded(
                        child: AppProgressBar(value: book.downloadProgress!),
                      ),
                      const SizedBox(width: Space.s),
                      IconButton(
                        tooltip: strings.t(L.bookPause),
                        icon: const Icon(Icons.pause, size: 18),
                        onPressed: () => repository.pauseDownload(book.id),
                      ),
                    ],
                  )
                else if (!book.downloaded)
                  Row(
                    children: [
                      AppBadge(label: strings.t(L.bookNotDownloaded)),
                      const Spacer(),
                      AppButton(
                        label: strings.t(L.bookDownload),
                        icon: Icons.download_outlined,
                        size: AppButtonSize.sm,
                        variant: AppButtonVariant.secondary,
                        onPressed: () async {
                          final started = await repository.startDownload(
                            book.id,
                          );
                          if (!started && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  strings.t(L.bookDownloadUnavailable),
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(child: AppProgressBar(value: book.readFraction)),
                      const SizedBox(width: Space.s),
                      Text(
                        '${Numerals.count(book.lastPage, isArabic: isArabic)}'
                        ' / ${Numerals.count(book.pages, isArabic: isArabic)}',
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

/// A file size the way a person reads it, not in bytes.
String bookSize(int bytes) {
  if (bytes <= 0) return '';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  // One decimal, from the file's own byte count: the user is deciding whether
  // to spend a download, so 10.8 MB must not read as 11 MB.
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
