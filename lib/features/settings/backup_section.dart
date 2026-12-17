import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../../data/backup/backup_service.dart';
import '../common/dialog_utils.dart';
import '../common/section_card.dart';
import '../common/toast.dart';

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
                if (password.text.length < 8) {
                  setState(() => error = strings.t(L.backupPasswordShort));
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
      final bytes = await ref.read(backupServiceProvider).createBackup(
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
      await ref.read(auditRepositoryProvider).record(
        'backup.create',
        strings.t(L.auditBackupCreated),
      );
      if (!mounted) return;
      showToast(context, '${strings.t(L.backupCreated)} ${file.path}');
    } catch (error) {
      if (!mounted) return;
      showToast(context, '${strings.t(L.backupFailed)} $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    final strings = context.strings;
    final picked =
        await FilePicker.pickFiles(dialogTitle: strings.t(L.backupRestore));
    if (picked.isEmpty || picked.first.path == null) return;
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
      await ref.read(auditRepositoryProvider).record(
        'backup.restore',
        strings.t(L.auditBackupRestored),
      );
      if (!mounted) return;
      showToast(context, strings.t(L.backupRestored));
    } catch (error) {
      if (!mounted) return;
      showToast(context, '${strings.t(L.backupWrongPassword)} $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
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
                    fontSize: 11.5,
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
        ],
      ),
    );
  }
}
