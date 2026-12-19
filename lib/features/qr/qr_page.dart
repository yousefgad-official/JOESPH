import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers.dart';
import '../../core/brand/brand.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/errors/guard.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/qr_scan.dart';
import '../../design/design.dart';
import '../common/page_scaffold.dart';
import '../common/section_card.dart';
import '../common/toast.dart';
import '../common/async_view.dart';
import '../common/destructive.dart';

/// Reading codes and making them. Everything stays on the device: the history is
/// a local table, nothing is uploaded.
class QrPage extends ConsumerStatefulWidget {
  const QrPage({super.key});

  @override
  ConsumerState<QrPage> createState() => _QrPageState();
}

class _QrPageState extends ConsumerState<QrPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  final TextEditingController _manual = TextEditingController();
  final TextEditingController _create = TextEditingController();
  MobileScannerController? _camera;
  bool _handling = false;
  bool _scanning = false;

  @override
  void initState() {
    super.initState();
    _camera = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      formats: const [BarcodeFormat.qrCode],
    );
  }

  @override
  void dispose() {
    _camera?.dispose();
    _manual.dispose();
    _create.dispose();
    _tabs.dispose();
    super.dispose();
  }

  /// Opens a link the code carried, after saying where it goes.
  ///
  /// A code can hold anything, and the one thing the user cannot see is where
  /// it leads: the address is shown before anything leaves the app, and the
  /// open happens only if they say yes.
  Future<void> _openLink(String payload) async {
    final strings = context.strings;
    final uri = Uri.tryParse(payload.trim());
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return;
    final host = uri.host;
    final confirmed = await showAppConfirm(
      context,
      title: strings.t(L.qrOpenTitle),
      message: strings.t(L.qrOpenBody).replaceFirst('{}', host),
      primaryLabel: strings.t(L.qrOpen),
      secondaryLabel: strings.t(L.cancel),
      icon: Icons.open_in_new,
    );
    if (!confirmed || !mounted) return;
    final opened = await guard(
      () => launchUrl(uri, mode: LaunchMode.externalApplication),
      onFailure: () {
        if (mounted) showToast(context, strings.t(S.actionFailed));
      },
    );
    if (!opened && mounted) showToast(context, strings.t(S.actionFailed));
  }

  Future<void> _save(String payload, {String format = 'qr'}) async {
    final trimmed = payload.trim();
    if (trimmed.isEmpty || _handling) return;
    _handling = true;
    await ref.read(qrRepositoryProvider).record(trimmed, format: format);
    _handling = false;
    if (!mounted) return;
    showToast(context, context.strings.t(L.qrRecord));
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final historyAsync = ref.watch(qrHistoryProvider);

    return AsyncGate<List<QrScan>>(
      value: historyAsync,
      onRetry: () => ref.invalidate(qrHistoryProvider),
      builder: (context, history) => PageScaffold(
        title: strings.t(L.qr),
        child: Column(
          children: [
            AnimatedBuilder(
              animation: _tabs,
              builder: (context, _) => AppSegmentedTabs(
                expanded: true,
                index: _tabs.index,
                onChanged: (index) => _tabs.animateTo(index),
                items: [strings.t(L.qrScanTab), strings.t(L.qrCreateTab)],
              ),
            ),
            const SizedBox(height: Space.s),
            Expanded(
              // The create tab draws a field, a code and two buttons. At a
              // third of the page the code was cut in half at the fold.
              flex: 3,
              child: TabBarView(
                controller: _tabs,
                children: [
                  _scanTab(strings, theme, history),
                  _createTab(strings, theme),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scanTab(AppStrings strings, ThemeData theme, List<QrScan> history) {
    return Column(
      children: [
        // The camera viewfinder only exists while the camera runs. Idle, the
        // screen shows a card at its own height: a 3:4 preview with no preview
        // in it is an empty frame pretending to be one.
        if (!_scanning)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(Space.l),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: Radii.cardBorder,
            ),
            child: Column(
              children: [
                Icon(
                  Icons.qr_code_scanner,
                  size: 40,
                  color: theme.colorScheme.secondary,
                ),
                const SizedBox(height: Space.m),
                AppButton(
                  label: strings.t(L.qrScanTab),
                  icon: Icons.photo_camera_outlined,
                  size: AppButtonSize.sm,
                  onPressed: () => setState(() => _scanning = true),
                ),
              ],
            ),
          )
        else
          Expanded(
            child: ClipRRect(
              borderRadius: Radii.cardBorder,
              child: MobileScanner(
                controller: _camera,
                errorBuilder: (context, error) => Container(
                  color: theme.colorScheme.surfaceContainerLow,
                  padding: const EdgeInsets.all(Space.l),
                  child: Center(
                    child: Text(
                      strings.t(L.qrCameraNote),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                onDetect: (capture) {
                  for (final barcode in capture.barcodes) {
                    final value = barcode.rawValue;
                    if (value != null && value.isNotEmpty) {
                      _save(value, format: barcode.format.name);
                    }
                  }
                },
              ),
            ),
          ),
        const SizedBox(height: Space.m),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _manual,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: strings.t(L.qrManualHint),
                ),
                onSubmitted: (value) => _save(value, format: 'manual'),
              ),
            ),
            const SizedBox(width: Space.s),
            // A button that does nothing when it is pressed is worse than a
            // button that says so: with an empty field it stays disabled.
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _manual,
              builder: (context, value, _) => FilledButton(
                onPressed: value.text.trim().isEmpty
                    ? null
                    : () => _save(value.text, format: 'manual'),
                child: Text(strings.t(L.qrRecord)),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.m),
        // The history card sits inside the tab, at the end of the content: on a
        // short screen the space that is left stays under the card instead of
        // opening a gap between the paste field and it.
        Expanded(
          flex: history.isEmpty ? 0 : 2,
          child: SectionCard(
            expand: history.isNotEmpty,
            title: strings.t(L.qrHistory),
            trailing: history.isEmpty
                ? null
                : TextButton(
                    onPressed: _confirmClearHistory,
                    child: Text(strings.t(L.qrClearHistory)),
                  ),
            child: history.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.qr_code_2_rounded,
                          size: 34,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: Space.s),
                        Text(
                          strings.t(L.qrEmptyHistory),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.paddingOf(context).bottom + 72,
                    ),
                    itemCount: history.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Space.s),
                    itemBuilder: (context, index) =>
                        _historyRow(strings, theme, history[index]),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _createTab(AppStrings strings, ThemeData theme) {
    final payload = _create.text.trim();
    // The action row sits outside the scroll view: on a short screen, or with
    // the keyboard open, a save button that scrolls away is a button the user
    // cannot find.
    return Column(
      children: [
        Expanded(
          child: ListView(
            // The field's label floats above its border, so the list needs room
            // above it: flush with the top, the label was cut in half by the
            // edge of the tab.
            padding: const EdgeInsets.only(top: Space.m),
            children: [
              TextField(
                controller: _create,
                // One line: a code is short, and the room it saves is the room
                // the code itself gets.
                maxLines: 1,
                decoration: InputDecoration(
                  hintText: strings.t(L.qrPayloadHint),
                  labelText: strings.t(L.qrPayloadHint),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: Space.m),
              Center(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // The code keeps its square shape but never grows past the
                    // room left in the card, so it is never cut off.
                    final side = (constraints.maxWidth * 0.6).clamp(
                      96.0,
                      180.0,
                    );
                    return Container(
                      padding: const EdgeInsets.all(Space.l),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: Radii.cardBorder,
                      ),
                      child: payload.isEmpty
                          ? SizedBox(
                              width: side,
                              height: side,
                              child: Center(
                                child: Text(
                                  strings.t(L.qrPayloadHint),
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.black54,
                                  ),
                                ),
                              ),
                            )
                          : QrImageView(
                              data: payload,
                              size: side,
                              backgroundColor: Colors.white,
                              // The modules keep the brand's navy instead of
                              // a fixed near-black, and they stay fixed rather
                              // than following the theme: a QR on a dark
                              // surface would stop scanning.
                              eyeStyle: const QrEyeStyle(
                                eyeShape: QrEyeShape.square,
                                color: Brand.darkNavy,
                              ),
                              dataModuleStyle: const QrDataModuleStyle(
                                dataModuleShape: QrDataModuleShape.square,
                                color: Brand.darkNavy,
                              ),
                            ),
                    );
                  },
                ),
              ),
              const SizedBox(height: Space.m),
            ],
          ),
        ),
        // A Wrap, not a Row: on a narrow phone the two Arabic labels do not
        // fit side by side and the row overflowed the screen edge.
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.s),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: Space.s,
            runSpacing: Space.s,
            children: [
              AppButton(
                label: strings.t(L.qrCopied),
                icon: Icons.copy_all_outlined,
                variant: AppButtonVariant.secondary,
                size: AppButtonSize.sm,
                onPressed: payload.isEmpty
                    ? null
                    : () async {
                        final copied = await guard(
                          () => Clipboard.setData(ClipboardData(text: payload)),
                          onFailure: () {
                            if (mounted) {
                              showToast(context, strings.t(S.actionFailed));
                            }
                          },
                        );
                        if (!copied || !mounted) return;
                        showToast(context, strings.t(L.qrCopied));
                      },
              ),
              AppButton(
                label: strings.t(L.qrRecord),
                icon: Icons.qr_code_2,
                size: AppButtonSize.sm,
                onPressed: payload.isEmpty ? null : () => _save(payload),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Clearing the whole history is not undoable from inside the app, so it asks
  /// first, in the destructive colour, the way deleting a file does.
  Future<void> _confirmClearHistory() async {
    final strings = context.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.t(L.qrClearHistory)),
        content: Text(strings.t(L.qrClearHistoryMessage)),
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
    await ref.read(qrRepositoryProvider).clear();
  }

  Widget _historyRow(AppStrings strings, ThemeData theme, QrScan scan) {
    final icon = switch (scan.kind) {
      QrKind.link => Icons.link,
      QrKind.email => Icons.alternate_email,
      QrKind.phone => Icons.call_outlined,
      QrKind.wifi => Icons.wifi,
      QrKind.contact => Icons.person_outline,
      QrKind.text => Icons.notes,
    };
    return Row(
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.secondary),
        const SizedBox(width: Space.s),
        Expanded(
          // A code is usually Latin inside an Arabic row. Left to right with the
          // ellipsis at the end, so the link reads from its beginning instead of
          // showing its tail: "...https://github.com/yousefgad-offi".
          child: Text(
            scan.payload,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.start,
            style: theme.textTheme.bodyMedium,
          ),
        ),
        if (scan.kind == QrKind.link)
          IconButton(
            tooltip: strings.t(L.qrOpen),
            onPressed: () => _openLink(scan.payload),
            icon: const Icon(Icons.open_in_new, size: 16),
          ),
        IconButton(
          tooltip: strings.t(L.copy),
          onPressed: () async {
            final copied = await guard(
              () => Clipboard.setData(ClipboardData(text: scan.payload)),
              onFailure: () {
                if (mounted) showToast(context, strings.t(S.actionFailed));
              },
            );
            if (!copied || !mounted) return;
            showToast(context, strings.t(L.qrCopied));
          },
          icon: const Icon(Icons.copy_all_outlined, size: 16),
        ),
        IconButton(
          tooltip: strings.t(L.delete),
          onPressed: () => ref.read(qrRepositoryProvider).remove(scan.id),
          icon: Icon(
            Icons.delete_outline,
            size: 16,
            color: destructiveTextColor(context),
          ),
        ),
      ],
    );
  }
}
