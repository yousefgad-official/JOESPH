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

  Widget _titled(ThemeData theme, BuildContext context) {
    final back = SectionBack.maybeOf(context);
    final resolved =
        leading ?? (back == null ? null : AppBackButton(onPressed: back));
    return _titleBlock(theme, control: resolved);
  }

  /// The title, the subtitle, and an optional control before the title.
  ///
  /// There is one place that draws the header: a control sits beside the title
  /// line, so the subtitle keeps its full width.
  ///
  /// The control decides the header's height. It used to sit in a [Stack] sized
  /// by the title line alone (28 at the theme's headline size), which cut the
  /// bottom off every control taller than that: the 44 back button lost 16
  /// points on every section page, and the 40 logo on the dashboard lost 12.
  /// A row grows to the control instead of clipping it.
  Widget _titleBlock(ThemeData theme, {Widget? control}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (control == null)
        Text(title, style: theme.textTheme.headlineSmall)
      else
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            control,
            const SizedBox(width: Space.s),
            Expanded(
              child: Text(title, style: theme.textTheme.headlineSmall),
            ),
          ],
        ),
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
