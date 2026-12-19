import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../app/providers.dart';
import '../../core/errors/guard.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/scanner/page_image.dart';
import '../../core/scanner/scan_pdf.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/document_item.dart';
import '../common/section_card.dart';
import 'scan_crop_page.dart';
import '../common/toast.dart';
import '../common/audit_log.dart';

/// One page on its way to a PDF: the bytes as they came off the camera, plus
/// the quarter turns the user applied.
/// The image work for one page, on its own isolate.
Uint8List _renderPage(List<Object> args) {
  final bytes = args[0] as Uint8List;
  final turns = args[1] as int;
  final filter = ScanFilter.values[args[2] as int];
  final turned = PageImage.rotate(bytes, turns);
  return PageImage.apply(turned, filter);
}

class _ScanPage {
  _ScanPage(this.original);

  final Uint8List original;
  int turns = 0;
}

/// The document scanner: capture pages with the camera or bring in photos,
/// turn them the right way up, put them in order, and write one PDF into the
/// document library. Nothing is uploaded anywhere.
class ScannerPage extends ConsumerStatefulWidget {
  const ScannerPage({super.key, this.initialPages = const <Uint8List>[]});

  /// Pages the screen starts with. The app always opens it empty; the
  /// screenshot test uses it to show the screen with a real page on it,
  /// because an emulator has no camera and no photo library.
  final List<Uint8List> initialPages;

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const ScannerPage()),
    );
  }

  @override
  ConsumerState<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends ConsumerState<ScannerPage> {
  final List<_ScanPage> _pages = <_ScanPage>[];
  final TextEditingController _title = TextEditingController();
  ScanFilter _filter = ScanFilter.grayscale;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    for (final bytes in widget.initialPages) {
      _pages.add(_ScanPage(bytes));
    }
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _addFromCamera() async {
    final strings = context.strings;
    try {
      final shot = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 92,
      );
      if (shot == null) return;
      await _addPaths([shot.path]);
    } catch (_) {
      if (mounted) showToast(context, strings.t(L.scanCameraUnavailable));
    }
  }

  Future<void> _addFromFiles() async {
    final picked = await guardValue<List<PlatformFile>>(
      () => FilePicker.pickFiles(
        dialogTitle: context.strings.t(L.scanAddPages),
        type: FileType.image,
      ),
      onFailure: () {
        if (mounted) showToast(context, context.strings.t(S.actionFailed));
      },
    );
    if (picked == null) return;
    final paths = [
      for (final file in picked)
        if (file.path != null) file.path!,
    ];
    if (paths.isEmpty) return;
    await _addPaths(paths);
  }

  Future<void> _addPaths(List<String> paths) async {
    for (final path in paths) {
      final bytes = await File(path).readAsBytes();
      if (bytes.isEmpty) continue;
      // Reading the file is async, and the user can leave the screen while it
      // runs: setState after that is a widget tree that is gone.
      if (!mounted) return;
      setState(() => _pages.add(_ScanPage(bytes)));
    }
  }

  /// Opens the corner screen for one page. The straightened photo replaces the
  /// page it came from, so the turns the user already applied are dropped.
  Future<void> _straighten(int index) async {
    final page = _pages[index];
    final result = await ScanCropPage.open(context, page.original);
    if (result == null || result.isEmpty || !mounted) return;
    setState(() {
      _pages[index] = _ScanPage(result);
    });
  }

  /// Runs off the UI thread: a phone photo is a few million pixels, and
  /// decoding, turning and filtering it on the frame thread froze the screen
  /// for as long as it took.
  Future<Uint8List> _render(_ScanPage page) => compute(
    _renderPage,
    <Object>[page.original, page.turns, _filter.index],
  );

  Future<void> _save() async {
    final strings = context.strings;
    if (_pages.isEmpty) return;
    setState(() => _busy = true);
    try {
      final rendered = <Uint8List>[];
      for (final page in _pages) {
        rendered.add(await _render(page));
      }
      final title = _title.text.trim().isEmpty
          ? strings.t(L.scanDefaultTitle)
          : _title.text.trim();
      final pdf = await ScanPdf.build(rendered, title: title);
      final documents = await getApplicationDocumentsDirectory();
      final folder = Directory('${documents.path}/scans');
      if (!await folder.exists()) await folder.create(recursive: true);
      final stamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .split('.')
          .first;
      final file = File('${folder.path}/scan-$stamp.pdf');
      await file.writeAsBytes(pdf, flush: true);
      await ref
          .read(documentRepositoryProvider)
          .add(
            path: file.path,
            title: '$title.pdf',
            kind: DocumentKind.pdf,
            sizeBytes: pdf.length,
          );
      recordAudit(ref, 'scan.save',
        '${strings.t(L.scanSaved)} · ${rendered.length}',);
      if (!mounted) return;
      showToast(context, strings.t(L.scanSaved));
      Navigator.of(context).pop();
    } catch (_) {
      if (mounted) showToast(context, strings.t(L.scanFailed));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.t(L.scanTitle)),
        actions: [
          // A disabled primary button with no reason on screen reads as a
          // broken control. The empty state already says what to do, so the
          // action appears with the first page.
          if (_pages.isNotEmpty)
            TextButton(
              onPressed: _busy ? null : _save,
              child: Text(strings.t(L.scanSave)),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(Space.m),
                children: [
                  SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _title,
                          decoration: InputDecoration(
                            labelText: strings.t(L.scanName),
                            prefixIcon: const Icon(Icons.description_outlined),
                          ),
                        ),
                        const SizedBox(height: Space.s),
                        Wrap(
                          spacing: Space.s,
                          runSpacing: Space.s,
                          children: [
                            FilledButton.icon(
                              onPressed: _busy ? null : _addFromCamera,
                              icon: const Icon(Icons.photo_camera_outlined),
                              label: Text(strings.t(L.scanCamera)),
                            ),
                            OutlinedButton.icon(
                              onPressed: _busy ? null : _addFromFiles,
                              icon: const Icon(Icons.photo_library_outlined),
                              label: Text(strings.t(L.scanAddPages)),
                            ),
                          ],
                        ),
                        const SizedBox(height: Space.s),
                        Text(
                          strings.t(L.scanFilter),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: Space.xs),
                        Wrap(
                          spacing: Space.xs,
                          children: [
                            for (final filter in ScanFilter.values)
                              ChoiceChip(
                                label: Text(switch (filter) {
                                  ScanFilter.original =>
                                    strings.t(L.scanFilterOriginal),
                                  ScanFilter.grayscale =>
                                    strings.t(L.scanFilterGrey),
                                  ScanFilter.contrast =>
                                    strings.t(L.scanFilterContrast),
                                }),
                                selected: _filter == filter,
                                onSelected: (_) =>
                                    setState(() => _filter = filter),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Space.m),
                  if (_pages.isEmpty)
                    SizedBox(
                      height: 180,
                      child: EmptyState(
                        icon: Icons.document_scanner_outlined,
                        title: strings.t(L.scanEmpty),
                        body: strings.t(L.scanEmptyHint),
                        action: FilledButton.icon(
                          onPressed: _addFromCamera,
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: Text(strings.t(L.scanCamera)),
                        ),
                      ),
                    )
                  else
                    // A reorderable list needs a bounded height: nested inside
                    // the page list with shrinkWrap it threw "vertical viewport
                    // was given unbounded height" the moment a page came back
                    // from the corner screen.
                    SizedBox(
                      height: (_pages.length * 100.0).clamp(100.0, 360.0),
                      child: ReorderableListView.builder(
                      physics: const ClampingScrollPhysics(),
                      itemCount: _pages.length,
                      onReorderItem: (from, to) => setState(() {
                        final page = _pages.removeAt(from);
                        // The target index is measured before the page comes
                        // out, so moving downwards lands one place too far.
                        _pages.insert(to > from ? to - 1 : to, page);
                      }),
                      itemBuilder: (context, index) {
                        final page = _pages[index];
                        return Padding(
                          key: ValueKey(index),
                          padding: const EdgeInsets.only(bottom: Space.s),
                          child: SectionCard(
                            padding: const EdgeInsets.all(Space.s),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: Radii.cardBorder,
                                  child: SizedBox(
                                    width: 56,
                                    height: 72,
                                    child: RotatedBox(
                                      quarterTurns: page.turns % 4,
                                      child: Image.memory(
                                        page.original,
                                        fit: BoxFit.cover,
                                        gaplessPlayback: true,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: Space.s),
                                Expanded(
                                  child: Text(
                                    '${strings.t(L.scanPage)} ${index + 1}',
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ),
                                IconButton(
                                  tooltip: strings.t(L.scanStraighten),
                                  onPressed: () => _straighten(index),
                                  icon: const Icon(Icons.crop_rotate),
                                ),
                                IconButton(
                                  tooltip: strings.t(L.scanRotate),
                                  onPressed: () => setState(
                                    () => page.turns = (page.turns + 1) % 4,
                                  ),
                                  icon: const Icon(Icons.rotate_90_degrees_cw),
                                ),
                                IconButton(
                                  tooltip: strings.t(L.delete),
                                  onPressed: () =>
                                      setState(() => _pages.removeAt(index)),
                                  icon: const Icon(Icons.close, size: 18),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      ),
                    ),
                ],
              ),
            ),
            if (_pages.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(Space.m),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _save,
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(
                      '${strings.t(L.scanSave)} · ${_pages.length}',
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
