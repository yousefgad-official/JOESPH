import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/tokens.dart';
import 'app_button.dart';

enum AppDialogTone { neutral, brand, danger, success }

/// The dialog: a question with two answers, or a short confirmation. It is
/// never used to show a form that belongs on a screen.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    this.message,
    this.icon,
    this.tone = AppDialogTone.neutral,
    this.primaryLabel = 'موافق',
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.destructive = false,
    this.child,
  });

  final String title;
  final String? message;
  final IconData? icon;
  final AppDialogTone tone;
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final bool destructive;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final accent = switch (tone) {
      AppDialogTone.neutral => c.textSecondary,
      AppDialogTone.brand => c.brand,
      AppDialogTone.danger => c.danger,
      AppDialogTone.success => c.success,
    };
    return Dialog(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: Space.xxl),
      shape: RoundedRectangleBorder(borderRadius: Radii.panelBorder),
      child: Padding(
        padding: const EdgeInsets.all(Space.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(Radii.sm),
                ),
                child: Icon(icon, color: accent, size: 22),
              ),
              const SizedBox(height: Space.l),
            ],
            Text(title, style: text.headlineSmall),
            if (message != null) ...[
              const SizedBox(height: Space.s),
              Text(
                message!,
                style: text.bodyMedium?.copyWith(color: c.textSecondary),
              ),
            ],
            if (child != null) ...[
              const SizedBox(height: Space.l),
              child!,
            ],
            const SizedBox(height: Space.xxl),
            Row(
              children: [
                if (secondaryLabel != null)
                  Expanded(
                    child: AppButton(
                      label: secondaryLabel!,
                      onPressed: onSecondary ?? () => Navigator.of(context).pop(),
                      variant: AppButtonVariant.secondary,
                      size: AppButtonSize.md,
                      expanded: true,
                    ),
                  ),
                if (secondaryLabel != null) const SizedBox(width: Space.m),
                Expanded(
                  child: AppButton(
                    label: primaryLabel,
                    onPressed: onPrimary,
                    variant: destructive
                        ? AppButtonVariant.danger
                        : AppButtonVariant.primary,
                    size: AppButtonSize.md,
                    expanded: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<bool> showAppConfirm(
  BuildContext context, {
  required String title,
  String? message,
  String primaryLabel = 'تأكيد',
  String secondaryLabel = 'إلغاء',
  bool destructive = false,
  IconData? icon,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (context) => AppDialog(
      title: title,
      message: message,
      icon: icon,
      tone: destructive ? AppDialogTone.danger : AppDialogTone.neutral,
      primaryLabel: primaryLabel,
      secondaryLabel: secondaryLabel,
      destructive: destructive,
      onPrimary: () => Navigator.of(context).pop(true),
      onSecondary: () => Navigator.of(context).pop(false),
    ),
  );
  return result ?? false;
}

/// A bottom sheet with the system's handle, title and actions. Forms live here
/// when they are short enough to finish in one sheet.
class AppSheet extends StatelessWidget {
  const AppSheet({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.closeLabel = 'إغلاق',
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String closeLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(Radii.xl),
        ),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + Space.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: Space.m),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: c.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.xl,
              Space.l,
              Space.xl,
              Space.s,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: text.titleLarge),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: text.bodySmall?.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                AppIconButton(
                  icon: Icons.close_rounded,
                  tone: AppIconButtonTone.plain,
                  size: 36,
                  tooltip: closeLabel,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: Space.xl),
              child: child,
            ),
          ),
          if (actionLabel != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.xl,
                Space.l,
                Space.xl,
                0,
              ),
              child: AppButton(
                label: actionLabel!,
                onPressed: onAction,
                expanded: true,
              ),
            ),
        ],
      ),
    );
  }
}

Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  String? subtitle,
  required Widget child,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (context) => AppSheet(
      title: title,
      subtitle: subtitle,
      actionLabel: actionLabel,
      onAction: onAction,
      child: child,
    ),
  );
}

/// A toast that reports what just happened, in the app's own voice.
void showAppToast(
  BuildContext context,
  String message, {
  IconData icon = Icons.check_circle_rounded,
  bool error = false,
}) {
  final c = context.colors;
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 3),
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(Space.l),
      backgroundColor: error ? c.danger : (c.isDark ? c.surfaceAlt : c.primary),
      shape: RoundedRectangleBorder(borderRadius: Radii.mdBorder),
      content: Row(
        children: [
          Icon(icon, size: 18, color: Colors.white),
          const SizedBox(width: Space.s),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
