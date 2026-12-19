import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/tokens.dart';

class AppNavItem {
  const AppNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// The phone navigation: four destinations and one action in the middle.
///
/// The middle button is not a destination: it opens the create sheet, which is
/// the only way to add anything to the app. That keeps "add" in one place and
/// out of every screen's header.
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.items,
    required this.index,
    required this.onSelect,
    this.onCreate,
    this.createLabel = 'إضافة',
  });

  final List<AppNavItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  /// The middle create button. Omitted, the bar is destinations only, which is
  /// what the five-tab bar the brief asks for needs.
  final VoidCallback? onCreate;
  final String createLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: Layout.bottomBarHeight,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i == 2 && onCreate != null) _createButton(context),
                Expanded(child: _destination(context, i)),
              ],
              if (items.length < 3 && onCreate != null) _createButton(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _destination(BuildContext context, int i) {
    final c = context.colors;
    final item = items[i];
    final selected = i == index;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelect(i),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? item.selectedIcon : item.icon,
              size: 23,
              color: selected ? c.brand : c.textTertiary,
            ),
            const SizedBox(height: 3),
            // The add button sits in the same row, so a tab has little width to
            // give: at a large text size "المساعد" was cut. Scaled to fit, the
            // label stays whole and stays one line.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                item.label,
                maxLines: 1,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  letterSpacing: 0,
                  color: selected ? c.brand : c.textTertiary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _createButton(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: createLabel,
      child: Tooltip(
        message: createLabel,
        child: GestureDetector(
          onTap: onCreate,
          child: Container(
            width: 84,
            alignment: Alignment.center,
            child: Container(
              width: Layout.navCreateSize,
              height: Layout.navCreateSize,
              decoration: BoxDecoration(
                color: c.brand,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: c.brand.withValues(alpha: 0.32),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(Icons.add_rounded, color: c.onBrand, size: 30),
            ),
          ),
        ),
      ),
    );
  }
}

/// The desktop navigation: a sidebar that collapses to icons, with the same
/// destinations as the phone bar plus the sections that do not fit there.
class AppSidebar extends StatelessWidget {
  const AppSidebar({
    super.key,
    required this.items,
    required this.index,
    required this.onSelect,
    required this.extended,
    required this.onToggle,
    this.footer,
    this.header,
    this.pinnedIndex,
  });

  final List<AppNavItem> items;
  final int index;
  final ValueChanged<int> onSelect;
  final bool extended;
  final VoidCallback onToggle;
  final Widget? footer;
  final Widget? header;

  /// An item that stays put above the collapse button instead of scrolling
  /// with the rest. Settings goes here: it is the one row wanted on every
  /// screen, and at thirteen rows it fell off the bottom of a 800-point rail
  /// and showed as a two-pixel sliver of its label.
  final int? pinnedIndex;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final width = extended ? Layout.railExtended : Layout.railWidth;
    return AnimatedContainer(
      duration: Motion.normal,
      width: width,
      decoration: BoxDecoration(
        color: c.surface,
        border: BorderDirectional(end: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            if (header != null)
              // Tighter than a page's padding on purpose: thirteen rows, a
              // header, the add button and the collapse button have to fit an
              // 800-point rail without a half-cut row at the bottom.
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.l,
                  vertical: Space.m,
                ),
                child: header,
              ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.s,
                  vertical: Space.xs,
                ),
                children: [
                  for (var i = 0; i < items.length; i++)
                    if (i != pinnedIndex) _railItem(context, i, width),
                ],
              ),
            ),
            if (pinnedIndex != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.s),
                child: _railItem(context, pinnedIndex!, width),
              ),
            if (footer != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.s,
                  vertical: Space.xs,
                ),
                child: footer,
              ),
            Padding(
              padding: const EdgeInsets.all(Space.s),
              child: GestureDetector(
                onTap: onToggle,
                child: Container(
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.surfaceAlt,
                    borderRadius: Radii.smBorder,
                  ),
                  child: Icon(
                    extended
                        ? Icons.keyboard_double_arrow_left_rounded
                        : Icons.keyboard_double_arrow_right_rounded,
                    size: 18,
                    color: c.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _railItem(BuildContext context, int i, double width) {
    final c = context.colors;
    final item = items[i];
    final selected = i == index;
    final content = Container(
      height: 46,
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: EdgeInsets.symmetric(horizontal: extended ? Space.m : 0),
      decoration: BoxDecoration(
        color: selected ? c.primarySoft : Colors.transparent,
        borderRadius: Radii.mdBorder,
      ),
      child: Row(
        mainAxisAlignment: extended
            ? MainAxisAlignment.start
            : MainAxisAlignment.center,
        children: [
          Icon(
            selected ? item.selectedIcon : item.icon,
            size: 21,
            color: selected ? c.brand : c.textTertiary,
          ),
          if (extended) ...[
            const SizedBox(width: Space.m),
            Expanded(
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected ? c.textPrimary : c.textSecondary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ],
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Tooltip(
        message: extended ? '' : item.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onSelect(i),
          child: content,
        ),
      ),
    );
  }
}
