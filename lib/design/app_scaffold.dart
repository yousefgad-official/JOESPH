import 'package:material_ui/material_ui.dart';

import '../core/format/numerals.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/tokens.dart';
import 'app_button.dart';
import 'section_back.dart';

/// A screen in the system: the same background, the same side padding, the same
/// header, on every page.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.children,
    this.title,
    this.subtitle,
    this.leading,
    this.actions,
    this.header,
    this.padded = true,
    this.scroll = true,
    this.bottomPadding = Space.massive,
    this.controller,
    this.headerSliver,
  });

  final List<Widget> children;
  final String? title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget>? actions;
  final Widget? header;
  final bool padded;
  final bool scroll;
  final double bottomPadding;
  final ScrollController? controller;
  final Widget? headerSliver;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final back = SectionBack.maybeOf(context);
    final backButton = back == null ? null : AppBackButton(onPressed: back);
    // A page that draws its own header gets the way back beside it, so the
    // arrow is in the same corner on every section that is not a tab.
    final top = header != null
        ? (backButton == null
              ? header
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    backButton,
                    const SizedBox(width: Space.m),
                    Expanded(child: header!),
                  ],
                ))
        : (title == null
              ? null
              : AppPageHeader(
                  title: title!,
                  subtitle: subtitle,
                  leading: leading ?? backButton,
                  actions: actions,
                ));

    final content = <Widget>[
      ?top,
      if (top != null) const SizedBox(height: Space.l),
      ...children,
    ];

    final body = Padding(
      padding: EdgeInsets.symmetric(horizontal: padded ? Layout.screen : 0),
      child: scroll
          ? ListView(
              controller: controller,
              padding: EdgeInsets.only(
                top: Space.l,
                // Clear the navigation bar and the system's own bottom inset, so
                // the last card of a page can always be scrolled into view.
                bottom:
                    bottomPadding +
                    MediaQuery.paddingOf(context).bottom +
                    Space.xl,
              ),
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              children: content,
            )
          : Padding(
              padding: const EdgeInsets.only(top: Space.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: content,
              ),
            ),
    );

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(bottom: false, child: body),
    );
  }
}

/// The header of a screen: an optional avatar or back button, the title, and up
/// to two actions. It is part of the scroll, not a floating bar, so the screen
/// keeps its calm top edge.
class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (leading != null) ...[leading!, const SizedBox(width: Space.m)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: text.headlineMedium),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    subtitle!,
                    style: text.bodySmall?.copyWith(color: c.textSecondary),
                  ),
                ),
            ],
          ),
        ),
        if (actions != null)
          Row(
            children: [
              for (var i = 0; i < actions!.length; i++) ...[
                if (i > 0) const SizedBox(width: Space.s),
                actions![i],
              ],
            ],
          ),
      ],
    );
  }
}

/// The round avatar that opens the profile. Initials only: the app has no
/// photo of the user and never asks for one.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.initials,
    this.size = 42,
    this.onTap,
    this.tone,
  });

  final String initials;
  final double size;
  final VoidCallback? onTap;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bg = tone ?? c.primary;
    final avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: c.border),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: c.onPrimary,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.34,
        ),
      ),
    );
    if (onTap == null) return avatar;
    return Semantics(
      button: true,
      label: 'الحساب',
      child: GestureDetector(onTap: onTap, child: avatar),
    );
  }
}

/// A small notification bell with a count. The dot is the accent colour and
/// only appears when there is something to read.
class AppNotificationButton extends StatelessWidget {
  const AppNotificationButton({
    super.key,
    this.count = 0,
    this.onPressed,
    this.tooltip = 'الإشعارات',
  });

  final int count;
  final VoidCallback? onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: GestureDetector(
          onTap: onPressed,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              AppIconButton(
                icon: Icons.notifications_none_rounded,
                tone: AppIconButtonTone.surface,
                onPressed: onPressed,
                tooltip: tooltip,
              ),
              if (count > 0)
                Positioned(
                  top: 8,
                  right: 9,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: c.accent,
                      borderRadius: Radii.chipBorder,
                      border: Border.all(color: c.bg, width: 2),
                    ),
                    child: Text(
                      Numerals.of(
                        count > 9 ? '9+' : '$count',
                        isArabic:
                            Localizations.localeOf(context).languageCode ==
                            'ar',
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
