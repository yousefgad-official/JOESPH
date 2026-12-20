import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/theme/app_theme.dart';
import 'toast.dart';

/// Shows notification access in Settings, and a persistent banner on every
/// screen while Android blocks reminders.
class NotificationPermissionNotice extends StatefulWidget {
  const NotificationPermissionNotice({
    super.key,
    this.banner = false,
    this.child,
  });

  final bool banner;
  final Widget? child;

  @override
  State<NotificationPermissionNotice> createState() =>
      _NotificationPermissionNoticeState();
}

class _NotificationPermissionNoticeState
    extends State<NotificationPermissionNotice>
    with WidgetsBindingObserver {
  ReminderPermissions? _permissions;
  bool _openingSettings = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      await NotificationService.initialize();
      final permissions = await NotificationService.check();
      if (mounted) setState(() => _permissions = permissions);
    } catch (_) {
      if (mounted) {
        setState(
          () => _permissions = ReminderPermissions(
            notificationsGranted: !Platform.isAndroid,
            exactAlarmsGranted: true,
          ),
        );
      }
    }
  }

  Future<void> _openSettings() async {
    if (_openingSettings) return;
    setState(() => _openingSettings = true);
    try {
      final opened = await NotificationService.openNotificationSettings();
      if (!opened && mounted) {
        showToast(context, context.strings.t(S.actionFailed));
      }
    } catch (_) {
      if (mounted) showToast(context, context.strings.t(S.actionFailed));
    } finally {
      if (mounted) setState(() => _openingSettings = false);
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final colors = context.colors;
    final enabled = _permissions?.notificationsGranted ?? !Platform.isAndroid;

    if (widget.banner) {
      if (!Platform.isAndroid || _permissions == null || enabled) {
        return widget.child ?? const SizedBox.shrink();
      }
      final banner = Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.warningSoft,
            border: Border.all(color: colors.border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    color: colors.textPrimary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      strings.t(S.notificationPermissionTitle),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                strings.t(S.notificationPermissionDisabled),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.textPrimary,
                  height: 1.4,
                ),
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: _openingSettings ? null : _openSettings,
                  icon: const Icon(Icons.settings_outlined),
                  label: Text(strings.t(S.notificationPermissionSettings)),
                ),
              ),
            ],
          ),
        ),
      );
      if (widget.child == null) return banner;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          banner,
          Expanded(child: widget.child!),
        ],
      );
    }

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        enabled
            ? Icons.notifications_active_outlined
            : Icons.notifications_off_outlined,
        color: colors.textPrimary,
      ),
      title: Text(strings.t(S.notificationPermissionTitle)),
      subtitle: Text(
        enabled
            ? strings.t(S.notificationPermissionEnabled)
            : strings.t(S.notificationPermissionDisabled),
      ),
      trailing: Platform.isAndroid
          ? IconButton(
              tooltip: strings.t(S.notificationPermissionSettings),
              onPressed: _openingSettings ? null : _openSettings,
              icon: const Icon(Icons.settings_outlined),
            )
          : null,
    );
  }
}
