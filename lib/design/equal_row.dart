import 'package:material_ui/material_ui.dart';

import '../core/theme/tokens.dart';
import 'app_chip.dart';

/// A row of chips or buttons that all have the same width and the same height,
/// on one line.
///
/// The owner's rule: in any screen, a group of buttons or filters is one line
/// of equal controls. Laid out at their natural size they grew with their
/// labels — a long word made one chip twice the width of the next — and a Wrap
/// put the last one alone on a second line, so the group read as two groups.
///
/// [children] are stretched to share the row evenly, and [height] gives them
/// one height even when their labels differ in length. Past the point where the
/// labels no longer fit, the row scrolls sideways rather than wrapping: one
/// line is the rule, and a chip that is out of sight is better than a row that
/// changes shape from screen to screen.
class EqualRow extends StatelessWidget {
  const EqualRow({
    super.key,
    required this.children,
    this.height = 48,
    this.spacing = Space.xs,
    this.scrollIfNeeded = false,
  });

  final List<Widget> children;
  final double height;
  final double spacing;

  /// When true the row keeps its one line by scrolling instead of squeezing.
  final bool scrollIfNeeded;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(width: spacing),
          Expanded(
            child: SizedBox(height: height, child: children[i]),
          ),
        ],
      ],
    );
    if (!scrollIfNeeded) return SizedBox(height: height, child: row);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: MediaQuery.sizeOf(context).width,
        child: SizedBox(height: height, child: row),
      ),
    );
  }
}

/// One filter chip that fills the space [EqualRow] gives it: the label is
/// centred and shortens with an ellipsis rather than widening the chip.
class EqualChip extends StatelessWidget {
  const EqualChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return AppChip(label: label, selected: selected, onTap: onTap, icon: icon);
  }
}
