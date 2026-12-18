import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../core/format/money.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/pdf/branded_pdf.dart';
import '../../domain/finance/totals.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/document_item.dart';
import '../common/page_scaffold.dart';
import 'pdf_reader_page.dart';
import 'scanner_page.dart';
import '../common/dialog_utils.dart';
import '../common/section_card.dart';
import '../common/toast.dart';
import '../common/async_view.dart';
import '../common/destructive.dart';

/// The document library: the user's own files, plus PDFs JOESPH creates with the
/// brand footer. Files are never copied into the app or uploaded.
class DocumentsPage extends ConsumerStatefulWidget {
  const DocumentsPage({super.key});

  @override
  ConsumerState<DocumentsPage> createState() => _DocumentsPageState();
}

enum _Sort { newest, oldest, name, size }

class _DocumentsPageState extends ConsumerState<DocumentsPage> {
  final TextEditingController _search = TextEditingController();
  bool _favouritesOnly = false;
  bool _recentOnly = false;
  DocumentKind? _kind;
  _Sort _sort = _Sort.newest;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _addDocuments() async {
    final files = await FilePicker.pickFiles(
      dialogTitle: context.strings.t(L.addDocuments),
      type: FileType.custom,
      allowedExtensions: const [
        'pdf',
        'doc',
        'docx',
        'rtf',
        'odt',
        'txt',
        'md',
        'csv',
        'png',
        'jpg',
        'jpeg',
        'webp',
      ],
    );
    if (files.isEmpty) return;
    final repository = ref.read(documentRepositoryProvider);
    for (final file in files) {
      final path = file.path;
      if (path == null) continue;
      await repository.add(
        path: path,
        title: file.name,
        sizeBytes: file.lengthSync() ?? 0,
      );
    }
    if (!mounted) return;
    showToast(context, context.strings.t(L.addDocuments));
  }

  /// Writes a branded PDF of this month's money summary into the app's own
  /// documents folder and adds it to the library.
  Future<void> _exportSummary() async {
    final strings = context.strings;
    final balances = ref.read(accountBalancesProvider).value ?? const [];
    final transactions = ref.read(monthTransactionsProvider).value ?? const [];
    final currency = ref.read(currencyProvider);

    final totals = totalsOf(transactions);
    final income = totals.incomeMinor;
    final expense = totals.expenseMinor;

    final lines = <String>[
      '${strings.t(L.finance)}: ${transactions.length}',
      '${strings.t(L.monthIncome)}: ${Money(income, currency).format()}',
      '${strings.t(L.monthExpense)}: ${Money(expense, currency).format()}',
      '${strings.t(L.netBalance)}: ${Money(income - expense, currency).format()}',
      for (final balance in balances)
        '${balance.account.name}: '
            '${Money(balance.balanceMinor, currency).format()}',
    ];

    // Building the PDF, writing it and filing it can each fail on a device with
    // no room or no documents folder. The button used to sit there doing
    // nothing when that happened; now the user is told.
    try {
      final bytes = await BrandedPdf.build(
        title: strings.t(L.monthlySummary),
        lines: lines,
      );
      final directory = await getApplicationDocumentsDirectory();
      final file = File(
        '${directory.path}/joesph-summary-'
        '${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
      await file.writeAsBytes(bytes);
      await ref
          .read(documentRepositoryProvider)
          .add(
            path: file.path,
            title: file.uri.pathSegments.last,
            sizeBytes: bytes.length,
          );
      if (!mounted) return;
      showToast(context, strings.t(L.exportPdfDone));
    } catch (_) {
      if (!mounted) return;
      showToast(context, strings.t(L.exportFailed));
    }
  }

  Future<void> _open(DocumentItem item) async {
    await ref.read(documentRepositoryProvider).markOpened(item.id);
    // PDFs get the app's own reader: it keeps the page the user stopped at.
    if (item.kind == DocumentKind.pdf &&
        item.path.toLowerCase().endsWith('.pdf')) {
      if (!mounted) return;
      await openPdf(context, path: item.path, title: item.title);
      return;
    }
    final result = await OpenFilex.open(item.path);
    if (!mounted) return;
    if (result.type != ResultType.done) {
      showToast(context, context.strings.t(L.pdfViewerNote));
    }
  }

  Future<void> _rename(DocumentItem item) async {
    final strings = context.strings;
    final controller = TextEditingController(text: item.title);
    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.t(L.fileRename)),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: strings.t(L.fileRenameHint)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(strings.t(L.cancel)),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: Text(strings.t(L.save)),
          ),
        ],
      ),
    );
    // The dialog is still animating out with a field holding this controller.
    releaseControllers([controller]);
    if (title == null || title.isEmpty || !mounted) return;
    await ref.read(documentRepositoryProvider).rename(item.id, title);
  }

  /// Saves a copy of the file where the user picks. On Android the picker
  /// hands back a content location the app cannot write to directly, so the
  /// bytes go through the platform's own save dialog; the library row stays as
  /// it is. A move deletes the old copy only after the new one is written.
  Future<void> _copyTo(DocumentItem item, {required bool move}) async {
    final strings = context.strings;
    final source = File(item.path);
    if (!await source.exists()) {
      if (mounted) showToast(context, strings.t(L.pdfOpenFailed));
      return;
    }
    if (!mounted) return;
    if (move) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(strings.t(L.fileMove)),
          content: Text(strings.t(L.fileMoveMessage)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(strings.t(L.cancel)),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(strings.t(L.fileMove)),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    final bytes = await source.readAsBytes();
    final name = item.path.split(Platform.pathSeparator).last;
    final saved = await FilePicker.saveFile(
      fileName: name,
      bytes: bytes,
      mimeType: 'application/octet-stream',
      dialogTitle: strings.t(L.chooseFolder),
    );
    if (saved == null || !mounted) return;

    if (move) {
      await source.delete();
      await ref.read(documentRepositoryProvider).remove(item.id);
    }
    if (!mounted) return;
    showToast(
      context,
      '${strings.t(move ? L.fileMoveDone : L.fileCopyDone)} ${saved.path}',
    );
  }

  Future<void> _share(DocumentItem item) async {
    final strings = context.strings;
    if (!await File(item.path).exists()) {
      if (mounted) showToast(context, strings.t(L.pdfOpenFailed));
      return;
    }
    await SharePlus.instance.share(
      ShareParams(files: [XFile(item.path)], subject: item.title),
    );
  }

  /// Deleting is the one action here that cannot be undone from the app, so it
  /// asks first and says exactly what it will and will not remove.
  Future<void> _confirmDelete(DocumentItem item) async {
    final strings = context.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.t(L.fileDelete)),
        content: Text(strings.t(L.fileDeleteMessage)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.t(L.cancel)),
          ),
          FilledButton(
            style: destructiveButtonStyle(dialogContext),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.t(L.delete)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(documentRepositoryProvider).remove(item.id);
  }

  String _kindLabel(AppStrings strings, DocumentKind kind) => switch (kind) {
    DocumentKind.pdf => 'PDF',
    DocumentKind.word => strings.t(L.documentsWord),
    DocumentKind.text => strings.t(L.documentsText),
    DocumentKind.image => strings.t(L.documentsImage),
    DocumentKind.other => strings.t(L.documentsOther),
  };

  String _size(int bytes) {
    if (bytes <= 0) return '';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  IconData _icon(DocumentKind kind) => switch (kind) {
    DocumentKind.pdf => Icons.picture_as_pdf_outlined,
    DocumentKind.word => Icons.description_outlined,
    DocumentKind.text => Icons.article_outlined,
    DocumentKind.image => Icons.image_outlined,
    DocumentKind.other => Icons.insert_drive_file_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final documentsAsync = ref.watch(documentsProvider);
    // The same rows the builder receives, for the search and filter below.
    final all = documentsAsync.value ?? const <DocumentItem>[];
    final query = _query.trim().toLowerCase();
    final visible = all.where((item) {
      if (_favouritesOnly && !item.favourite) return false;
      if (_recentOnly && item.openedAt == null) return false;
      if (_kind != null && item.kind != _kind) return false;
      if (query.isEmpty) return true;
      return item.title.toLowerCase().contains(query);
    }).toList();
    visible.sort(switch (_sort) {
      _Sort.newest => (a, b) => b.addedAt.compareTo(a.addedAt),
      _Sort.oldest => (a, b) => a.addedAt.compareTo(b.addedAt),
      _Sort.name => (a, b) => a.title.toLowerCase().compareTo(
        b.title.toLowerCase(),
      ),
      _Sort.size => (a, b) => b.sizeBytes.compareTo(a.sizeBytes),
    });

    return AsyncGate<List<DocumentItem>>(
      value: documentsAsync,
      onRetry: () => ref.invalidate(documentsProvider),
      builder: (context, all) => PageScaffold(
        title: strings.t(L.documents),
        actions: [
          // One primary action per screen: opening the scanner. Adding files and
          // exporting are outlined so the eye has one place to go first.
          FilledButton.icon(
            onPressed: () => ScannerPage.open(context),
            icon: const Icon(Icons.document_scanner_outlined, size: 18),
            label: Text(strings.t(L.scanOpen)),
          ),
          const SizedBox(width: Space.s),
          OutlinedButton.icon(
            onPressed: _addDocuments,
            icon: const Icon(Icons.note_add_outlined, size: 18),
            label: Text(strings.t(L.addDocuments)),
          ),
          const SizedBox(width: Space.s),
          OutlinedButton.icon(
            onPressed: _exportSummary,
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: Text(strings.t(L.exportPdf)),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _search,
              decoration: InputDecoration(
                isDense: true,
                hintText: strings.t(L.searchDocuments),
                prefixIcon: const Icon(Icons.search, size: 20),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: Space.m),
            Wrap(
              spacing: Space.s,
              children: [
                ChoiceChip(
                  label: Text(strings.t(L.allGroups)),
                  selected: !_favouritesOnly,
                  onSelected: (_) => setState(() => _favouritesOnly = false),
                ),
                ChoiceChip(
                  label: Text(strings.t(L.favouritesOnly)),
                  selected: _favouritesOnly,
                  onSelected: (_) => setState(() => _favouritesOnly = true),
                ),
                ChoiceChip(
                  label: Text(strings.t(L.recentFiles)),
                  selected: _recentOnly,
                  onSelected: (value) => setState(() => _recentOnly = value),
                ),
                for (final kind in const [
                  DocumentKind.pdf,
                  DocumentKind.word,
                  DocumentKind.text,
                  DocumentKind.image,
                ])
                  Tooltip(
                    message: _kindLabel(strings, kind),
                    child: FilterChip(
                      label: Icon(_icon(kind), size: 16),
                      selected: _kind == kind,
                      onSelected: (selected) =>
                          setState(() => _kind = selected ? kind : null),
                    ),
                  ),
                PopupMenuButton<_Sort>(
                  tooltip: strings.t(L.fileSort),
                  initialValue: _sort,
                  onSelected: (value) => setState(() => _sort = value),
                  itemBuilder: (context) => [
                    for (final option in _Sort.values)
                      PopupMenuItem(
                        value: option,
                        child: Text(switch (option) {
                          _Sort.newest => strings.t(L.sortNewest),
                          _Sort.oldest => strings.t(L.sortOldest),
                          _Sort.name => strings.t(L.sortName),
                          _Sort.size => strings.t(L.sortSize),
                        }),
                      ),
                  ],
                  child: Chip(
                    avatar: const Icon(Icons.sort, size: 16),
                    label: Text(switch (_sort) {
                      _Sort.newest => strings.t(L.sortNewest),
                      _Sort.oldest => strings.t(L.sortOldest),
                      _Sort.name => strings.t(L.sortName),
                      _Sort.size => strings.t(L.sortSize),
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.m),
            Expanded(
              child: visible.isEmpty
                  ? Center(
                      child: SectionCard(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.folder_open_outlined,
                              size: 42,
                              color: theme.colorScheme.secondary,
                            ),
                            const SizedBox(height: Space.m),
                            Text(
                              strings.t(L.emptyDocuments),
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: Space.s),
                            Text(
                              strings.t(L.emptyDocumentsHint),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                height: 1.6,
                              ),
                            ),
                            const SizedBox(height: Space.m),
                            Text(
                              strings.t(L.documentsLocalNote),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 11,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.paddingOf(context).bottom + 96,
                      ),
                      itemCount: visible.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: Space.s),
                      itemBuilder: (context, index) {
                        final item = visible[index];
                        return Material(
                          color: theme.colorScheme.surfaceContainerLow,
                          borderRadius: Radii.cardBorder,
                          child: InkWell(
                            borderRadius: Radii.cardBorder,
                            onTap: () => _open(item),
                            child: Padding(
                              padding: const EdgeInsets.all(Space.m),
                              child: Row(
                                children: [
                                  Icon(
                                    _icon(item.kind),
                                    color: theme.colorScheme.secondary,
                                  ),
                                  const SizedBox(width: Space.m),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          // A Latin file name in an Arabic row
                                          // else loses its start to the ellipsis.
                                          textDirection:
                                              item.title.isNotEmpty &&
                                                  item.title.codeUnitAt(0) <
                                                      0x600
                                              ? TextDirection.ltr
                                              : null,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          [
                                            if (_size(item.sizeBytes)
                                                .isNotEmpty)
                                              _size(item.sizeBytes),
                                            item.kind.name.toUpperCase(),
                                          ].join(' · '),
                                          textDirection: TextDirection.ltr,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                fontSize: 11,
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: context.strings.t(L.favorites),
                                    onPressed: () => ref
                                        .read(documentRepositoryProvider)
                                        .toggleFavourite(item.id),
                                    icon: Icon(
                                      item.favourite
                                          ? Icons.star
                                          : Icons.star_outline,
                                      size: 20,
                                      color: item.favourite
                                          ? theme.colorScheme.secondary
                                          : theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: strings.t(L.openDocument),
                                    onPressed: () => _open(item),
                                    icon: const Icon(
                                      Icons.open_in_new,
                                      size: 18,
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    tooltip: strings.t(L.fileActions),
                                    onSelected: (action) {
                                      switch (action) {
                                        case 'rename':
                                          _rename(item);
                                        case 'share':
                                          _share(item);
                                        case 'copy':
                                          _copyTo(item, move: false);
                                        case 'move':
                                          _copyTo(item, move: true);
                                        case 'delete':
                                          _confirmDelete(item);
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      PopupMenuItem(
                                        value: 'rename',
                                        child: Text(strings.t(L.fileRename)),
                                      ),
                                      PopupMenuItem(
                                        value: 'share',
                                        child: Text(strings.t(L.fileShare)),
                                      ),
                                      PopupMenuItem(
                                        value: 'copy',
                                        child: Text(strings.t(L.fileCopy)),
                                      ),
                                      PopupMenuItem(
                                        value: 'move',
                                        child: Text(strings.t(L.fileMove)),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Text(
                                          strings.t(L.fileDelete),
                                          style: TextStyle(
                                            color: destructiveTextColor(
                                              context,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                    icon: const Icon(Icons.more_vert, size: 18),
                                  ),
                                ],
                              ),
                            ),
                          ),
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
