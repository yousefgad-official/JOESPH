import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/tokens.dart';

enum AppCardTone { surface, alt, brand, navy }

/// The one card in the system. A card is a white sheet on cream with a hairline
/// and the softest shadow in the scale; it never carries a gradient.
class AppCard extends StatefulWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Space.l),
    this.onTap,
    this.tone = AppCardTone.surface,
    this.elevated = false,
    this.radius = Radii.xl,
    this.border = true,
    this.clip = false,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final AppCardTone tone;
  final bool elevated;
  final double radius;
  final bool border;
  final bool clip;

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, edge) = switch (widget.tone) {
      AppCardTone.surface => (c.surface, c.border),
      AppCardTone.alt => (c.surfaceAlt, c.border),
      AppCardTone.brand => (c.brand, Colors.transparent),
      AppCardTone.navy => (c.isDark ? c.surfaceAlt : c.primary, Colors.transparent),
    };

    final tappable = widget.onTap != null;
    final scale = _pressed ? 0.992 : 1.0;

    final card = AnimatedScale(
      scale: scale,
      duration: Motion.fast,
      child: AnimatedContainer(
        duration: Motion.fast,
        padding: widget.padding,
        decoration: BoxDecoration(
          color: tappable && _hovered
              ? Color.alphaBlend(
                  (c.isDark ? Colors.white : Colors.black).withValues(
                    alpha: 0.02,
                  ),
                  bg,
                )
              : bg,
          borderRadius: BorderRadius.circular(widget.radius),
          border: widget.border ? Border.all(color: edge) : null,
          boxShadow: widget.elevated
              ? (c.isDark ? Elevation.e1 : Elevation.e2)
              : Elevation.e1,
        ),
        // A Material ancestor for the cards that hold a ListTile: without it
        // the tile's ink and background paint nowhere, and the framework says
        // so in debug.
        child: Material(
          type: MaterialType.transparency,
          child: widget.child,
        ),
      ),
    );

    final wrapped = widget.clip
        ? ClipRRect(
            borderRadius: BorderRadius.circular(widget.radius),
            child: card,
          )
        : card;

    if (!tappable) return wrapped;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: wrapped,
      ),
    );
  }
}

/// The heading of a block inside a screen: a title, an optional line under it,
/// and one action on the far side.
class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.trailing,
    this.padding = EdgeInsets.zero,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? trailing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleMedium),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: text.bodySmall?.copyWith(color: c.textSecondary),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
          if (actionLabel != null)
            _InlineAction(label: actionLabel!, onTap: onAction),
        ],
      ),
    );
  }
}

class _InlineAction extends StatelessWidget {
  const _InlineAction({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        // A text link is still a control: the padding takes the touch area to
        // the 48 a thumb needs while the label keeps its size.
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          alignment: AlignmentDirectional.centerStart,
          padding: const EdgeInsets.symmetric(
            horizontal: Space.s,
            vertical: Space.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: text.labelMedium?.copyWith(
                  color: onTap == null ? c.textTertiary : c.brand,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.arrow_back_rounded
                    : Icons.arrow_forward_rounded,
                // Pinned left-to-right: these arrow glyphs mirror themselves
                // under RTL, which would turn "forward" back the way it came.
                textDirection: TextDirection.ltr,
                size: 15,
                color: onTap == null ? c.textTertiary : c.brand,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A labelled value pair used inside cards, for example "الميزانية / ١٢٠٠٠".
class AppKeyValue extends StatelessWidget {
  const AppKeyValue({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.align = CrossAxisAlignment.start,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          label,
          style: text.labelSmall?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: text.titleSmall?.copyWith(color: valueColor ?? c.textPrimary),
        ),
      ],
    );
  }
}
