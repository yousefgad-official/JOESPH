import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/tokens.dart';
import 'app_chip.dart';

/// One row in a list: an icon tile, a title, a supporting line and one trailing
/// element. Every list in the app is built from this, so rows line up across
/// screens.
class AppListTile extends StatelessWidget {
  const AppListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.iconColor,
    this.iconBackground,
    this.leading,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.showChevron = false,
    this.dense = false,
    this.titleStrike = false,
    this.badge,
    this.padding = const EdgeInsets.symmetric(
      horizontal: Space.l,
      vertical: Space.m,
    ),
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? iconColor;
  final Color? iconBackground;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool showChevron;
  final bool dense;
  final bool titleStrike;
  final AppBadge? badge;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final rtl = Directionality.of(context) == TextDirection.rtl;

    // The row is measured so the trailing widget can be capped at a share of
    // it. Unbounded, a long amount at text size 1.8 took the whole row: the
    // title collapsed to zero width and the amount ran 11 px off the screen.
    // Below the cap nothing changes, which is every row at the normal size.
    final row = LayoutBuilder(
      builder: (context, constraints) {
        final trailingCap = constraints.maxWidth.isFinite
            ? constraints.maxWidth * 0.55
            : double.infinity;
        return Row(
          children: [
            if (leading != null)
              leading!
            else if (icon != null)
              Container(
                width: dense ? 34 : 40,
                height: dense ? 34 : 40,
                decoration: BoxDecoration(
                  color: iconBackground ?? c.surfaceAlt,
                  borderRadius: BorderRadius.circular(Radii.sm),
                ),
                child: Icon(
                  icon,
                  size: dense ? 17 : 19,
                  color: iconColor ?? c.textSecondary,
                ),
              ),
            if (leading != null || icon != null) const SizedBox(width: Space.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleSmall?.copyWith(
                            fontSize: dense ? 14 : 15,
                            decoration: titleStrike
                                ? TextDecoration.lineThrough
                                : null,
                            color: titleStrike ? c.textTertiary : c.textPrimary,
                          ),
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: Space.s),
                        badge!,
                      ],
                    ],
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: c.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: Space.s),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: trailingCap),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: trailing!,
                ),
              ),
            ],
            if (showChevron)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: Space.s),
                child: Icon(
                  rtl
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  // Pinned, because the glyph mirrors itself under RTL.
                  textDirection: TextDirection.ltr,
                  size: 20,
                  color: c.textTertiary,
                ),
              ),
          ],
        );
      },
    );

    if (onTap == null && onLongPress == null) {
      return Padding(padding: padding, child: row);
    }

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(Radii.md),
      child: Padding(padding: padding, child: row),
    );
  }
}

/// A round check control used by tasks and habits. It is a real button: it
/// toggles, and it says what it will do to a screen reader.
class AppCheckCircle extends StatelessWidget {
  const AppCheckCircle({
    super.key,
    required this.checked,
    this.onChanged,
    this.size = 26,
    this.tone,
    this.semanticLabel,
  });

  final bool checked;
  final ValueChanged<bool>? onChanged;
  final double size;
  final Color? tone;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final active = tone ?? c.primary;
    final enabled = onChanged != null;
    return Semantics(
      checked: checked,
      enabled: enabled,
      label: semanticLabel,
      child: GestureDetector(
        onTap: enabled ? () => onChanged!(!checked) : null,
        child: AnimatedContainer(
          duration: Motion.fast,
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: checked ? active : Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(
              color: checked ? active : (enabled ? c.border : c.divider),
              width: 1.8,
            ),
          ),
          child: checked
              ? Icon(Icons.check_rounded, size: size * 0.62, color: c.onPrimary)
              : null,
        ),
      ),
    );
  }
}
