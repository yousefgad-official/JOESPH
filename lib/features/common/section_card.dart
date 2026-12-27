import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';

/// The one card shape used across the app.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    this.title,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(Space.l),
    this.onTap,
    this.expand = false,
    this.tint,
  });

  final String? title;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// A colour the card takes on, for a note that the user gave one.
  final Color? tint;

  /// Give the child the card's remaining height instead of its natural height.
  ///
  /// A card whose child scrolls needs this: a list laid out in a card that
  /// sizes itself to its child is handed unbounded height, and the viewport
  /// throws. Off by default, so the ordinary card still hugs its content.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(
                  child: Text(title!, style: theme.textTheme.titleMedium),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: Space.m),
          ],
          if (expand) Expanded(child: child) else child,
        ],
      ),
    );

    return Card(
      color: tint,
      child: onTap == null
          ? content
          : InkWell(
              onTap: onTap,
              borderRadius: Radii.panelBorder,
              child: content,
            ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      // Scrolls instead of overflowing when it is given a short box.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.secondary.withValues(alpha: 0.12),
              ),
              child: Icon(icon, size: 30, color: theme.colorScheme.secondary),
            ),
            const SizedBox(height: Space.l),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: Space.s),
            Text(
              body,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (action != null) ...[const SizedBox(height: Space.l), action!],
          ],
        ),
      ),
    );
  }
}
