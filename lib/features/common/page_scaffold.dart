import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';
import '../../design/section_back.dart';

/// A section page inside the shell: header on top, content below.
///
/// It deliberately does not create its own [Scaffold]; the shell owns the one
/// that carries the navigation.
class PageScaffold extends StatelessWidget {
  const PageScaffold({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const <Widget>[],
    this.actionsBesideTitle = false,
    this.leading,
    required this.child,
    this.maxContentWidth = 1180,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  /// Keeps the actions on the title row, with the subtitle beneath it.
  /// Used by the dashboard for its compact greeting header.
  final bool actionsBesideTitle;

  /// Shown before the title, for a screen that is not one of the tabs and
  /// needs a way back. Null everywhere else, and then the header is exactly
  /// what it was.
  final Widget? leading;
  final Widget child;
  final double maxContentWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxContentWidth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.l, Space.l, Space.l, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (actionsBesideTitle && actions.isNotEmpty) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: _titleLine(
                          theme,
                          control: _leadingControl(context),
                        ),
                      ),
                      const SizedBox(width: Space.l),
                      ...actions,
                    ],
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: Space.xs),
                    Text(
                      subtitle!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ] else if (MediaQuery.sizeOf(context).width < 620 &&
                    actions.isNotEmpty) ...[
                  // Most phone pages keep actions under the title so the title
                  // can use the full width. The dashboard opts into an inline
                  // row because its greeting and quick controls are compact.
                  _titled(theme, context),
                  const SizedBox(height: Space.m),
                  Wrap(
                    spacing: Space.s,
                    runSpacing: Space.xs,
                    children: actions,
                  ),
                ] else
                  Row(
                    children: [
                      Expanded(child: _titled(theme, context)),
                      ...actions,
                    ],
                  ),
                const SizedBox(height: Space.l),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _titled(ThemeData theme, BuildContext context) => _titleBlock(
    theme,
    control: _leadingControl(context),
  );

  Widget? _leadingControl(BuildContext context) {
    final back = SectionBack.maybeOf(context);
    return leading ?? (back == null ? null : AppBackButton(onPressed: back));
  }

  /// The title line, subtitle, and optional control before the title.
  ///
  /// A row grows to the control instead of clipping it. The dashboard can also
  /// place that line beside its actions without moving the subtitle into their
  /// hit targets.
  Widget _titleBlock(ThemeData theme, {Widget? control}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _titleLine(theme, control: control),
      if (subtitle != null) ...[
        const SizedBox(height: 2),
        Text(
          subtitle!,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ],
  );

  Widget _titleLine(ThemeData theme, {Widget? control}) {
    if (control == null) {
      return Text(title, style: theme.textTheme.headlineSmall);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        control,
        const SizedBox(width: Space.s),
        Expanded(
          child: Text(title, style: theme.textTheme.headlineSmall),
        ),
      ],
    );
  }
}
