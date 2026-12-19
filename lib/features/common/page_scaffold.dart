import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';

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
    this.leading,
    required this.child,
    this.maxContentWidth = 1180,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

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
                // On a phone the actions go under the title instead of beside
                // it: sharing one row squeezed the title until every word
                // wrapped, which looked broken.
                if (MediaQuery.sizeOf(context).width < 620 &&
                    actions.isNotEmpty) ...[
                  _titled(theme),
                  const SizedBox(height: Space.m),
                  Wrap(
                    spacing: Space.s,
                    runSpacing: Space.xs,
                    children: actions,
                  ),
                ] else
                  Row(
                    children: [
                      Expanded(child: _titled(theme)),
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

  Widget _titled(ThemeData theme) {
    if (leading == null) return _titleBlock(theme);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        leading!,
        const SizedBox(width: Space.s),
        Expanded(child: _titleBlock(theme)),
      ],
    );
  }

  Widget _titleBlock(ThemeData theme) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: theme.textTheme.headlineSmall),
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
}
