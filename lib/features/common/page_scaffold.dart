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
    if (resolved == null) return _titleBlock(theme);
    // The control sits beside the title without changing the header's height:
    // a taller header pushes the whole page down, which is a bigger change
    // than the one being made.
    // Only the title line gives the control room. The subtitle keeps the full
    // width: narrowing it wrapped a long disclaimer and pushed the page down.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          alignment: AlignmentDirectional.topStart,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 44),
              child: Text(title, style: theme.textTheme.headlineSmall),
            ),
            PositionedDirectional(top: 0, start: 0, child: resolved),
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
