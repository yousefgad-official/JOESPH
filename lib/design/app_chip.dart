import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/format/numerals.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/tokens.dart';

enum AppChipTone { neutral, brand, accent, success, warning, danger }

/// A filter chip: a small pill that switches a list, never a decoration.
/// Selected is a solid navy pill with a white label; unselected is a hairline
/// on the card colour.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
    this.count,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final int? count;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final fg = selected ? c.onPrimary : c.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: Motion.fast,
          // 48 is the smallest a control a thumb aims at should be; 38 was
          // under it on every filter row in the app.
          height: compact ? 38 : 48,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? Space.m : Space.l,
          ),
          decoration: BoxDecoration(
            color: selected ? c.primary : c.surface,
            borderRadius: Radii.chipBorder,
            border: Border.all(color: selected ? c.primary : c.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 5),
              ],
              // Flexible and unbroken: a label that does not fit is shortened
              // with an ellipsis instead of being sliced by the pill's edge,
              // and the tracking the Latin label style carries is dropped for
              // Arabic, where it only widens the word.
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelMedium?.copyWith(
                    fontSize: compact ? 12 : 13,
                    letterSpacing: context.strings.isArabic ? 0 : null,
                    color: fg,
                  ),
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.18)
                        : c.surfaceAlt,
                    borderRadius: Radii.chipBorder,
                  ),
                  child: Text(
                    // The chip's count is a number on screen like any other:
                    // it reads in the screen's own digits.
                    Numerals.of('$count', isArabic: context.strings.isArabic),
                    style: text.labelSmall?.copyWith(
                      fontSize: 11,
                      color: selected ? c.onPrimary : c.textSecondary,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A small status label. Tones carry meaning: brand for "in progress",
/// accent for "needs you", success for done, warning for due soon, danger for
/// overdue.
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.tone = AppChipTone.neutral,
    this.icon,
    this.dot = false,
  });

  final String label;
  final AppChipTone tone;
  final IconData? icon;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final (bg, fg) = switch (tone) {
      AppChipTone.neutral => (c.surfaceAlt, c.textSecondary),
      AppChipTone.brand => (c.brandSoft, c.brand),
      AppChipTone.accent => (c.accentSoft, c.accentInk),
      AppChipTone.success => (c.successSoft, c.success),
      AppChipTone.warning => (c.warningSoft, c.warning),
      AppChipTone.danger => (c.dangerSoft, c.danger),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: Radii.chipBorder),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: text.labelSmall?.copyWith(color: fg, letterSpacing: 0),
          ),
        ],
      ),
    );
  }
}

/// A pill switch used where two or three views share one screen
/// (اليوم / الأسبوع / الشهر). The selected half is a solid navy pill.
class AppSegmentedTabs extends StatelessWidget {
  const AppSegmentedTabs({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.expanded = false,
  });

  final List<String> items;
  final int index;
  final ValueChanged<int> onChanged;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final row = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: Radii.chipBorder,
        border: Border.all(color: c.border),
      ),
      child: Row(
        mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
        children: [
          for (var i = 0; i < items.length; i++)
            expanded
                ? Expanded(child: _tab(context, i, text))
                : _tab(context, i, text),
        ],
      ),
    );
    return row;
  }

  Widget _tab(BuildContext context, int i, TextTheme text) {
    final c = context.colors;
    final selected = i == index;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: () => onChanged(i),
        child: AnimatedContainer(
          duration: Motion.fast,
          padding: const EdgeInsets.symmetric(
            horizontal: Space.l,
            vertical: Space.s,
          ),
          decoration: BoxDecoration(
            color: selected ? c.primary : Colors.transparent,
            borderRadius: Radii.chipBorder,
          ),
          child: Center(
            child: Text(
              items[i],
              maxLines: 1,
              style: text.labelMedium?.copyWith(
                color: selected ? c.onPrimary : c.textSecondary,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
