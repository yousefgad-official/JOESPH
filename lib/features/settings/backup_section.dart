import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/errors/guard.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../../core/backup/auto_backup.dart';
import '../../core/backup/backup_crypto.dart';
import '../../core/backup/auto_backup_folder.dart';
import '../../core/format/dates.dart';
import '../../data/backup/auto_backup_runner.dart';
import '../../data/backup/backup_service.dart';
import '../../data/backup/sheet_backup.dart';
import '../../data/backup/sheet_codec.dart';
import '../../domain/models/app_settings.dart';
import '../common/dialog_utils.dart';
import '../common/section_card.dart';
import '../common/toast.dart';
import '../common/audit_log.dart';

/// Create an encrypted backup, or restore one. Both ask for a password that
/// only the user knows: the app stores no copy of it and cannot recover it.
class BackupSection extends ConsumerStatefulWidget {
  const BackupSection({super.key});

  @override
  ConsumerState<BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends ConsumerState<BackupSection> {
  bool _busy = false;

  Future<String?> _askPassword({
    required String title,
    required bool confirm,
    int minLength = 8,
  }) async {
    final strings = context.strings;
    final password = TextEditingController();
    final again = TextEditingController();
    String? error;
    final result = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(title),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 380),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: password,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: strings.t(L.backupPassword),
                    ),
                  ),
                  if (confirm) ...[
                    const SizedBox(height: Space.m),
                    TextField(
                      controller: again,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: strings.t(L.backupPasswordAgain),
                      ),
                    ),
                  ],
                  if (error != null) ...[
                    const SizedBox(height: Space.s),
                    Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: Space.m),
                  Text(
                    strings.t(L.backupPasswordNote),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(strings.t(L.cancel)),
            ),
            FilledButton(
              onPressed: () {
                if (password.text.length < minLength) {
                  setState(
                    () => error = minLength > 8
                        ? Numerals.of(
                            strings.t(L.autoBackupPasswordShort),
                            isArabic: strings.isArabic,
                          )
                        : Numerals.of(
                            strings.t(L.backupPasswordShort),
                            isArabic: strings.isArabic,
                          ),
                  );
                  return;
                }
                if (confirm && password.text != again.text) {
                  setState(() => error = strings.t(L.backupPasswordMismatch));
                  return;
                }
                Navigator.of(context).pop(password.text);
              },
              child: Text(strings.t(L.save)),
            ),
          ],
        ),
      ),
    );
    releaseControllers([password, again]);
    return result;
  }

  Future<void> _create() async {
    final strings = context.strings;
    final password = await _askPassword(
      title: strings.t(L.backupCreate),
      confirm: true,
    );
    if (password == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final bytes = await ref
          .read(backupServiceProvider)
          .createBackup(
            password: password,
            appVersion: ref.read(appVersionProvider),
          );
      final directory = await getApplicationDocumentsDirectory();
      final file = await writeBackupFile(bytes: bytes, directory: directory);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/octet-stream')],
          subject: file.uri.pathSegments.last,
        ),
      );
      recordAudit(ref, 'backup.create', strings.t(L.auditBackupCreated));
      if (!mounted) return;
      showToast(context, '${strings.t(L.backupCreated)} ${file.path}');
    } catch (error) {
      if (!mounted) return;
      showToast(context, strings.t(L.backupFailed));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<Directory> _autoBackupFolder() => resolveAutoBackupFolder();

  Future<void> _toggleAutoBackup(bool enable) async {
    final strings = context.strings;
    final settings = ref.read(settingsProvider).value;
    if (settings == null) return;
    final repository = ref.read(settingsRepositoryProvider);
    if (!enable) {
      await AutoBackup.forgetPassword();
      await repository.write(settings.copyWith(autoBackupEnabled: false));
      return;
    }
    final password = await _askPassword(
      title: strings.t(L.autoBackupPassword),
      confirm: true,
      minLength: AutoBackup.minPasswordLength,
    );
    if (password == null || !mounted) return;
    await AutoBackup.rememberPassword(password);
    setState(() => _busy = true);
    try {
      final folder = await _autoBackupFolder();
      await repository.write(
        settings.copyWith(autoBackupEnabled: true, autoBackupPath: folder.path),
      );
      final file = await AutoBackupRunner.runIfDue(
        db: ref.read(databaseProvider),
        settingsRepository: repository,
        directory: folder.parent,
        appVersion: ref.read(appVersionProvider),
        password: password,
      );
      if (!mounted) return;
      await _showPasswordOnce(password, file?.path ?? folder.path);
    } catch (_) {
      if (mounted) showToast(context, strings.t(L.backupFailed));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The password is shown once, with a copy button, because a backup nobody
  /// can open is worse than no backup.
  Future<void> _showPasswordOnce(String password, String path) async {
    final strings = context.strings;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.t(L.autoBackupSavePassword)),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 420),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(Space.m),
                  decoration: BoxDecoration(
                    color: Theme.of(dialogContext)
                        .colorScheme
                        .secondaryContainer,
                    borderRadius: Radii.cardBorder,
                  ),
                  child: SelectableText(
                    password,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: Space.s),
                Text(
                  strings.t(L.autoBackupPasswordWarning),
                  style: TextStyle(
                    color: Theme.of(dialogContext).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: Space.s),
                Text(
                  '${strings.t(L.autoBackupPath)} $path',
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              final copied = await guard(
                () => Clipboard.setData(ClipboardData(text: password)),
                onFailure: () {
                  if (dialogContext.mounted) {
                    showToast(dialogContext, strings.t(S.actionFailed));
                  }
                },
              );
              if (copied && dialogContext.mounted) {
                showToast(dialogContext, strings.t(L.copy));
              }
            },
            icon: const Icon(Icons.copy_all_outlined, size: 16),
            label: Text(strings.t(L.copy)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(strings.t(L.save)),
          ),
        ],
      ),
    );
  }

  Future<void> _shareLatestBackup() async {
    final strings = context.strings;
    // Every way out of here used to be a bare return: no folder chosen, no
    // folder on disk, no backup in it, and the button did nothing at all.
    final path = ref.read(settingsProvider).value?.autoBackupPath;
    if (path == null) {
      showToast(context, strings.t(L.autoBackupNoneYet));
      return;
    }
    final folder = Directory(path);
    if (!await folder.exists()) {
      if (!mounted) return;
      showToast(context, strings.t(L.autoBackupNoneYet));
      return;
    }
    final files = await folder
        .list()
        .where((entity) => entity.path.endsWith('.joesph'))
        .cast<File>()
        .toList();
    if (files.isEmpty) {
      if (!mounted) return;
      showToast(context, strings.t(L.autoBackupNoneYet));
      return;
    }
    files.sort((a, b) => b.path.compareTo(a.path));
    final shared = await guard(
      () => SharePlus.instance.share(
        ShareParams(
          files: [XFile(files.first.path)],
          subject: files.first.uri.pathSegments.last,
        ),
      ),
      onFailure: () {
        if (mounted) showToast(context, context.strings.t(S.actionFailed));
      },
    );
    if (!shared || !mounted) return;
    showToast(context, strings.t(L.autoBackupShare));
  }

  /// The workbook, or the five csv files, that open outside the app.
  Future<void> _exportSheets({required bool csv}) async {
    final strings = context.strings;
    setState(() => _busy = true);
    try {
      final tables = await SheetBackup(ref.read(databaseProvider))
          .exportTables();
      final directory = await getApplicationDocumentsDirectory();
      final stamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .split('.')
          .first;
      if (!csv) {
        final file = File('${directory.path}/joesph-$stamp.xlsx');
        await file.writeAsBytes(SheetCodec.encodeXlsx(tables), flush: true);
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile(
                file.path,
                mimeType:
                    'application/vnd.openxmlformats-officedocument.'
                    'spreadsheetml.sheet',
              ),
            ],
            subject: file.uri.pathSegments.last,
          ),
        );
        if (!mounted) return;
        showToast(context, '${strings.t(L.backupCreated)} ${file.path}');
      } else {
        final folder = Directory('${directory.path}/joesph-$stamp-csv');
        await folder.create(recursive: true);
        final files = <XFile>[];
        for (final table in tables) {
          final file = File('${folder.path}/${_fileSafe(table.name)}.csv');
          await file.writeAsBytes(SheetCodec.encodeCsv(table), flush: true);
          files.add(XFile(file.path, mimeType: 'text/csv'));
        }
        await SharePlus.instance.share(
          ShareParams(files: files, subject: 'joesph-$stamp'),
        );
        if (!mounted) return;
        showToast(context, '${strings.t(L.backupCreated)} ${folder.path}');
      }
      recordAudit(
        ref,
        csv ? 'backup.exportCsv' : 'backup.exportXlsx',
        strings.t(L.auditJsonExported),
      );
    } catch (_) {
      if (!mounted) return;
      showToast(context, strings.t(L.backupFailed));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Reads a workbook or a csv back, showing what will land before it does.
  Future<void> _importSheets() async {
    final strings = context.strings;
    final picked = await guardValue<List<PlatformFile>>(
      () => FilePicker.pickFiles(
        dialogTitle: strings.t(L.sheetImport),
        type: FileType.custom,
        allowedExtensions: const ['xlsx', 'csv'],
      ),
      onFailure: () {
        if (mounted) showToast(context, strings.t(S.actionFailed));
      },
    );
    if (picked == null || picked.isEmpty || picked.first.path == null) return;
    final path = picked.first.path!;
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      final bytes = Uint8List.fromList(await File(path).readAsBytes());
      final name = path.split(Platform.pathSeparator).last;
      final tables = path.toLowerCase().endsWith('.csv')
          ? [
              SheetTable(
                name: name.replaceAll(
                  RegExp(r'\.csv$', caseSensitive: false),
                  '',
                ),
                rows: SheetCodec.decodeCsv(utf8.decode(bytes)),
              ),
            ]
          : SheetCodec.decodeXlsx(bytes);
      final backup = SheetBackup(ref.read(databaseProvider));
      final preview = await backup.inspect(tables);
      if (!mounted) return;
      if (preview.totalRows == 0) {
        showToast(context, strings.t(L.sheetImportNothing));
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(strings.t(L.sheetImportConfirm)),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 380),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(strings.t(L.sheetImportRows)),
                  for (final entry in preview.counts.entries)
                    if (entry.value > 0)
                      Text(
                        '${_sheetTitle(entry.key)}: ${Numerals.of('${entry.value}', isArabic: strings.isArabic)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                  if (preview.hasErrors) ...[
                    const SizedBox(height: Space.s),
                    Text(
                      strings.t(L.sheetImportErrors),
                      style: TextStyle(
                        color: Theme.of(dialogContext).colorScheme.error,
                      ),
                    ),
                    for (final error in preview.errors.take(8))
                      Text(
                        '${error.sheet} · ${Numerals.of('${error.row}', isArabic: strings.isArabic)} · ${error.message}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    if (preview.errors.length > 8)
                      Text(
                        '${strings.t(L.sheetImportMore)} ${Numerals.of('${preview.errors.length - 8}', isArabic: strings.isArabic)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                  ],
                  const SizedBox(height: Space.s),
                  Text(
                    strings.t(L.backupRestoreNote),
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(strings.t(L.cancel)),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(strings.t(L.sheetImportConfirm)),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      await backup.apply(tables);
      recordAudit(ref, 'backup.importSheets', strings.t(L.auditJsonImported));
      if (!mounted) return;
      showToast(context, strings.t(L.backupRestored));
    } catch (_) {
      if (!mounted) return;
      showToast(context, strings.t(L.jsonImportFailed));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _sheetTitle(String kind) =>
      SheetBackup.sheetTitles[kind] ?? kind;

  static String _fileSafe(String name) =>
      name.replaceAll(RegExp(r'[\\/:*?"<>|\s]'), '-');

  Future<void> _restore() async {
    final strings = context.strings;
    final picked = await guardValue<List<PlatformFile>>(
      () => FilePicker.pickFiles(dialogTitle: strings.t(L.backupRestore)),
      onFailure: () {
        if (mounted) showToast(context, strings.t(S.actionFailed));
      },
    );
    if (picked == null || picked.isEmpty || picked.first.path == null) return;
    final file = File(picked.first.path!);
    final bytes = Uint8List.fromList(await file.readAsBytes());
    if (!mounted) return;
    final password = await _askPassword(
      title: strings.t(L.backupRestore),
      confirm: false,
    );
    if (password == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final service = ref.read(backupServiceProvider);
      // Read it first, so the user sees what will replace their data before
      // anything is deleted.
      final preview = await service.inspect(bytes: bytes, password: password);
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(strings.t(L.backupRestoreConfirm)),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 380),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${strings.t(L.backupMadeOn)} ${preview.createdAt}'),
                  Text(
                    '${strings.t(L.backupAppVersion)} ${preview.appVersion}',
                  ),
                  Text('${strings.t(L.backupRows)} ${preview.totalRows}'),
                  const SizedBox(height: Space.s),
                  Text(
                    strings.t(L.backupRestoreWarning),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(strings.t(L.cancel)),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(strings.t(L.backupRestoreNow)),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      await service.restore(bytes: bytes, password: password);
      ref.invalidate(accountsProvider);
      ref.invalidate(monthTransactionsProvider);
      ref.invalidate(notesProvider);
      ref.invalidate(tasksProvider);
      ref.invalidate(settingsProvider);
      recordAudit(ref, 'backup.restore', strings.t(L.auditBackupRestored));
      if (!mounted) return;
      showToast(context, strings.t(L.backupRestored));
    } on BackupFormatException catch (error) {
      if (!mounted) return;
      // A wrong password is one of five things that can go wrong here, and
      // saying it every time sends the user hunting for a password that was
      // never the problem.
      showToast(context, switch (error.problem) {
        BackupProblem.wrongPassword => strings.t(L.backupWrongPassword),
        BackupProblem.newerFormat => strings.t(L.backupNewerVersion),
        BackupProblem.corrupt => strings.t(L.backupCorrupt),
        BackupProblem.database => strings.t(L.backupFailed),
        BackupProblem.unknown => strings.t(L.backupFailed),
      });
    } catch (_) {
      if (!mounted) return;
      showToast(context, strings.t(L.backupFailed));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    return SectionCard(
      title: strings.t(L.backupSection),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.lock_outline,
                size: 16,
                color: theme.colorScheme.secondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.t(L.backupNote),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    height: 1.5,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          OutlinedButton.icon(
            onPressed: _busy ? null : _create,
            icon: const Icon(Icons.save_alt, size: 18),
            label: Text(strings.t(L.backupCreate)),
          ),
          const SizedBox(height: Space.s),
          OutlinedButton.icon(
            onPressed: _busy ? null : _restore,
            icon: const Icon(Icons.restore, size: 18),
            label: Text(strings.t(L.backupRestore)),
          ),
          const SizedBox(height: Space.s),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _exportSheets(csv: false),
                  icon: const Icon(Icons.table_chart_outlined, size: 18),
                  label: Text(strings.t(L.sheetExport)),
                ),
              ),
              const SizedBox(width: Space.s),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _exportSheets(csv: true),
                  icon: const Icon(Icons.description_outlined, size: 18),
                  label: Text(strings.t(L.sheetExportCsv)),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.s),
          OutlinedButton.icon(
            onPressed: _busy ? null : _importSheets,
            icon: const Icon(Icons.file_open_outlined, size: 18),
            label: Text(strings.t(L.sheetImport)),
          ),
          const Divider(height: Space.l),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: settings.autoBackupEnabled,
            onChanged: _busy ? null : _toggleAutoBackup,
            title: Text(strings.t(L.autoBackup)),
            subtitle: Text(
              // The copy carries a Latin digit on purpose: the strings keep
              // Latin and the screen writes them in the interface's digits.
              Numerals.of(
                strings.t(L.autoBackupNote),
                isArabic: strings.isArabic,
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          if (settings.autoBackupEnabled)
            Wrap(
              spacing: Space.xs,
              children: [
                for (final days in const [1, 3, 7])
                  ChoiceChip(
                    label: Text('$days'),
                    selected: settings.autoBackupEveryDays == days,
                    onSelected: (_) => ref
                        .read(settingsRepositoryProvider)
                        .write(settings.copyWith(autoBackupEveryDays: days)),
                  ),
              ],
            ),
          if (settings.autoBackupPath != null)
            Padding(
              padding: const EdgeInsets.only(top: Space.xs),
              child: SelectableText(
                '${strings.t(L.autoBackupPath)} ${settings.autoBackupPath}',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          if (settings.autoBackupEnabled)
            OutlinedButton.icon(
              onPressed: _busy ? null : _shareLatestBackup,
              icon: const Icon(Icons.ios_share, size: 18),
              label: Text(strings.t(L.autoBackupShare)),
            ),
          if (settings.lastAutoBackupAt != null)
            Padding(
              padding: const EdgeInsets.only(top: Space.xs),
              child: Text(
                '${strings.t(L.autoBackupLast)} '
                '${Dates.fullDate(settings.lastAutoBackupAt!, strings.locale.languageCode)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
