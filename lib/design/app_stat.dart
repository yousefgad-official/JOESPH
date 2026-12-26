import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/tokens.dart';
import 'app_chip.dart';

/// A metric: a label, the number, and what changed. The number is the loudest
/// thing in the tile; everything else supports it.
class AppStatTile extends StatelessWidget {
  const AppStatTile({
    super.key,
    required this.label,
    required this.value,
    this.caption,
    this.delta,
    this.deltaUp = true,
    this.icon,
    this.tone,
    this.onTap,
    this.compact = false,
    this.valueMinScale = 1.0,
  });

  final String label;
  final String value;
  final String? caption;

  /// A percentage or an amount, already formatted, for example "+12%".
  final String? delta;
  final bool deltaUp;
  final IconData? icon;
  final Color? tone;
  final VoidCallback? onTap;
  final bool compact;

  /// The smallest share of the requested text size the value may be drawn at.
  /// The default, 1.0, keeps the old behaviour: the value shrinks as far as the
  /// box needs, which at a large text size drew a balance at 0.55 of its normal
  /// size - smaller than the size the user asked to get away from. Set below 1
  /// and the value stops at that share and takes a second line instead.
  final double valueMinScale;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final accent = tone ?? c.brand;
    // A tint of the ink at 12% behind the ink itself reads 2.45 when the tone
    // is the brand orange. The tint stays the accent; the glyph on it takes the
    // ink that is measured against it.
    final ink = tone == null || tone == c.accent ? c.accentInk : accent;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 16, color: ink),
              ),
              const SizedBox(width: Space.s),
            ],
            Expanded(
              child: Text(
                label,
                // Two lines: at a large text size "مصروف الشهر" lost its last
                // word to an ellipsis and read "مصروف ال…".
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.labelSmall?.copyWith(color: c.textSecondary),
              ),
            ),
          ],
        ),
        SizedBox(height: compact ? Space.s : Space.m),
        if (valueMinScale < 1.0)
          LayoutBuilder(
            builder: (context, constraints) {
              // FittedBox gives its child the width the child asks for and then
              // scales it down to fit, so a child capped at width / floor can
              // never be scaled below the floor: it wraps instead.
              final cap = constraints.maxWidth.isFinite
                  ? constraints.maxWidth / valueMinScale
                  : double.infinity;
              return FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: cap),
                  child: Text(
                    value,
                    maxLines: 2,
                    style: (compact ? text.titleLarge : text.headlineMedium)
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              );
            },
          )
        else
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              maxLines: 1,
              style: (compact ? text.titleLarge : text.headlineMedium)
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        if (caption != null || delta != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              if (delta != null) ...[
                Icon(
                  deltaUp
                      ? Icons.trending_up_rounded
                      : Icons.trending_down_rounded,
                  size: 14,
                  color: deltaUp ? c.success : c.danger,
                ),
                const SizedBox(width: 3),
                Text(
                  delta!,
                  style: text.labelSmall?.copyWith(
                    color: deltaUp ? c.success : c.danger,
                    letterSpacing: 0,
                  ),
                ),
                if (caption != null) const SizedBox(width: 5),
              ],
              if (caption != null)
                Expanded(
                  child: Text(
                    caption!,
                    // Two lines: "with opening balances" does not fit beside
                    // the amount on a 393-wide card in English, and one line
                    // cut it to "with opening bala…".
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: c.textTertiary),
                  ),
                ),
            ],
          ),
        ],
      ],
    );

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(compact ? Space.m : Space.l),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(Radii.lg),
          border: Border.all(color: c.border),
        ),
        child: content,
      ),
    );
  }
}

/// The small round icon that heads a section card, tinted by role.
class AppIconBadge extends StatelessWidget {
  const AppIconBadge({
    super.key,
    required this.icon,
    this.tone,
    this.size = 38,
  });

  final IconData icon;
  final Color? tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = tone ?? c.brand;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: c.isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(icon, size: size * 0.5, color: color),
    );
  }
}

/// A trend line for a headline number: "أفضل من الأسبوع اللي فات".
class AppDeltaChip extends StatelessWidget {
  const AppDeltaChip({
    super.key,
    required this.label,
    this.up = true,
    this.neutral = false,
  });

  final String label;
  final bool up;
  final bool neutral;

  @override
  Widget build(BuildContext context) {
    final tone = neutral
        ? AppChipTone.neutral
        : (up ? AppChipTone.success : AppChipTone.danger);
    return AppBadge(
      label: label,
      tone: tone,
      icon: neutral
          ? null
          : (up ? Icons.trending_up_rounded : Icons.trending_down_rounded),
    );
  }
}
