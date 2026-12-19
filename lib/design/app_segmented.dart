import 'package:material_ui/material_ui.dart';

/// A segmented choice, clipped to its own outline.
///
/// Material paints the selected segment's fill as a rectangle inside the
/// button's rounded outline, so on a rounded control the fill's corners poke
/// through the curve at both ends. The clip belongs to the control, not to each
/// of the screens that use it.
class AppSegmented<T> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onSelectionChanged,
    this.showSelectedIcon = false,
    this.expandedInsets,
  });

  final List<ButtonSegment<T>> segments;
  final Set<T> selected;
  final ValueChanged<Set<T>>? onSelectionChanged;
  final bool showSelectedIcon;

  /// Material lets the button size itself; a screen that wants it to fill the
  /// row passes `EdgeInsets.zero`.
  final EdgeInsets? expandedInsets;

  @override
  Widget build(BuildContext context) {
    final button = SegmentedButton<T>(
      segments: segments,
      selected: selected,
      onSelectionChanged: onSelectionChanged,
      showSelectedIcon: showSelectedIcon,
      expandedInsets: expandedInsets,
    );
    // The button's own shape is a stadium, so the clip is one too: it takes the
    // height and rounds the ends by half of it.
    return ClipRRect(
      borderRadius: BorderRadius.circular(40),
      child: button,
    );
  }
}
