import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/tokens.dart';
import 'app_button.dart';

/// The four states every list and screen can be in, drawn once.
///
/// Empty: says what would be here and offers the one action that fills it.
/// Error: says what failed, keeps the retry next to it.
/// Loading: a skeleton with the shape of the content, not a spinner in a void.
/// Success: a confirmation that the thing happened.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: Space.xl,
        vertical: compact ? Space.xl : Space.giant,
      ),
      child: SingleChildScrollView(
        child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 52 : 64,
            height: compact ? 52 : 64,
            decoration: BoxDecoration(
              color: c.brandSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: compact ? 24 : 28,
              color: c.brand,
            ),
          ),
          SizedBox(height: compact ? Space.m : Space.l),
          Text(
            title,
            textAlign: TextAlign.center,
            style: text.titleSmall,
          ),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(color: c.textSecondary),
            ),
          ],
          if (actionLabel != null) ...[
            const SizedBox(height: Space.l),
            AppButton(
              label: actionLabel!,
              onPressed: onAction,
              size: AppButtonSize.md,
            ),
          ],
        ],
        ),
      ),
    );
  }
}

class AppErrorState extends StatelessWidget {
  const AppErrorState({
    super.key,
    required this.title,
    this.message,
    this.onRetry,
    this.retryLabel = 'إعادة المحاولة',
    this.compact = false,
  });

  final String title;
  final String? message;
  final VoidCallback? onRetry;
  final String retryLabel;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: Space.xl,
        vertical: compact ? Space.xl : Space.giant,
      ),
      child: SingleChildScrollView(
        child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 52 : 64,
            height: compact ? 52 : 64,
            decoration: BoxDecoration(
              color: c.dangerSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.priority_high_rounded,
              size: compact ? 24 : 28,
              color: c.danger,
            ),
          ),
          SizedBox(height: compact ? Space.m : Space.l),
          Text(title, textAlign: TextAlign.center, style: text.titleSmall),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(color: c.textSecondary),
            ),
          ],
          if (onRetry != null) ...[
            const SizedBox(height: Space.l),
            AppButton(
              label: retryLabel,
              onPressed: onRetry,
              variant: AppButtonVariant.secondary,
              size: AppButtonSize.md,
              icon: Icons.refresh_rounded,
            ),
          ],
        ],
        ),
      ),
    );
  }
}

/// A skeleton block. The pulse is slow enough to read as "working", not as an
/// animation to watch.
class AppSkeleton extends StatefulWidget {
  const AppSkeleton({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 8,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<AppSkeleton> createState() => _AppSkeletonState();
}

class _AppSkeletonState extends State<AppSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: Color.lerp(
            c.surfaceAlt,
            c.border,
            0.25 + _controller.value * 0.45,
          ),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

/// The loading shape of a list of rows.
class AppListSkeleton extends StatelessWidget {
  const AppListSkeleton({super.key, this.rows = 4});

  final int rows;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        for (var i = 0; i < rows; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.m),
            child: Row(
              children: [
                const AppSkeleton(width: 40, height: 40, radius: 12),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppSkeleton(width: 160 + (i % 3) * 40),
                      const SizedBox(height: 8),
                      const AppSkeleton(width: 96, height: 10),
                    ],
                  ),
                ),
                const SizedBox(width: Space.m),
                const AppSkeleton(width: 44, height: 18, radius: 9),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: Space.s),
          child: Text(
            '…',
            style: TextStyle(color: c.textTertiary, fontSize: 1),
          ),
        ),
      ],
    );
  }
}

/// A confirmation, not a decoration: it is used after an action has actually
/// succeeded.
class AppSuccessBanner extends StatelessWidget {
  const AppSuccessBanner({
    super.key,
    required this.title,
    this.message,
    this.onClose,
  });

  final String title;
  final String? message;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(Space.l),
      decoration: BoxDecoration(
        color: c.successSoft,
        borderRadius: Radii.mdBorder,
        border: Border.all(color: c.success.withValues(alpha: 0.24)),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_rounded, color: c.success, size: 20),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: text.labelMedium?.copyWith(color: c.success),
                ),
                if (message != null)
                  Text(
                    message!,
                    style: text.bodySmall?.copyWith(color: c.textSecondary),
                  ),
              ],
            ),
          ),
          if (onClose != null)
            GestureDetector(
              onTap: onClose,
              child: Icon(Icons.close_rounded, size: 18, color: c.success),
            ),
        ],
      ),
    );
  }
}
