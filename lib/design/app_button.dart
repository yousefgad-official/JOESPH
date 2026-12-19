import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/tokens.dart';

enum AppButtonVariant {
  /// The one action a screen is about: navy pill, white label.
  primary,

  /// A brand-coloured action: cobalt fill.
  brand,

  /// A quieter action next to a primary one.
  secondary,

  /// Text only, for "see all" and inline actions.
  ghost,

  /// Destructive. Never the default action of a screen.
  danger,
}

enum AppButtonSize { sm, md, lg }

/// The button, with every state it can be in: default, hover, pressed, focus,
/// disabled and loading. A loading button keeps its width and refuses taps, so
/// the layout never jumps while work is in flight.
class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.lg,
    this.icon,
    this.trailingIcon,
    this.loading = false,
    this.expanded = false,
    this.disabled = false,
    this.tooltip,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool loading;
  final bool expanded;
  final bool disabled;
  final String? tooltip;

  bool get _enabled => !disabled && !loading && onPressed != null;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  double get _height => switch (widget.size) {
    AppButtonSize.sm => 38,
    AppButtonSize.md => 46,
    AppButtonSize.lg => 52,
  };

  EdgeInsets get _padding => switch (widget.size) {
    AppButtonSize.sm => const EdgeInsets.symmetric(horizontal: Space.m),
    AppButtonSize.md => const EdgeInsets.symmetric(horizontal: Space.l),
    AppButtonSize.lg => const EdgeInsets.symmetric(horizontal: Space.xxl),
  };

  double get _fontSize => switch (widget.size) {
    AppButtonSize.sm => 13,
    AppButtonSize.md => 14,
    AppButtonSize.lg => 15,
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = widget._enabled;
    final (bg, fg, border) = _colors(c, enabled);

    final content = Row(
      mainAxisSize: widget.expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.loading)
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        else if (widget.icon != null)
          Icon(widget.icon, size: _fontSize + 4, color: fg),
        if (widget.loading || widget.icon != null) const SizedBox(width: Space.s),
        Flexible(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: DefaultTextStyle.of(context).style.fontFamily,
              fontSize: _fontSize,
              fontWeight: FontWeight.w600,
              color: fg,
              height: 1.2,
            ),
          ),
        ),
        if (widget.trailingIcon != null) ...[
          const SizedBox(width: Space.s),
          Icon(widget.trailingIcon, size: _fontSize + 4, color: fg),
        ],
      ],
    );

    final button = FocusableActionDetector(
      enabled: enabled,
      onShowFocusHighlight: (value) => setState(() => _focused = value),
      mouseCursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
          onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
          onTap: enabled ? widget.onPressed : null,
          child: AnimatedScale(
            scale: _pressed ? 0.985 : 1,
            duration: Motion.fast,
            child: AnimatedContainer(
              duration: Motion.fast,
              height: _height,
              padding: _padding,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: Radii.chipBorder,
                border: border == null ? null : Border.all(color: border),
                boxShadow: _focused
                    ? [
                        BoxShadow(
                          color: c.brand.withValues(alpha: 0.35),
                          blurRadius: 0,
                          spreadRadius: 3,
                        ),
                      ]
                    : null,
              ),
              child: content,
            ),
          ),
        ),
      ),
    );

    final sized = widget.expanded
        ? SizedBox(width: double.infinity, child: button)
        : button;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: widget.tooltip == null
          ? sized
          : Tooltip(message: widget.tooltip!, child: sized),
    );
  }

  /// Returns (background, foreground, border) for the current state.
  (Color, Color, Color?) _colors(JoesphColors c, bool enabled) {
    Color overlay(Color base, double amount) =>
        Color.alphaBlend((c.isDark ? Colors.white : Colors.black).withValues(
          alpha: amount,
        ), base);

    switch (widget.variant) {
      case AppButtonVariant.primary:
        if (!enabled) return (c.primarySoft, c.textTertiary, null);
        var bg = c.primary;
        if (_hovered) bg = overlay(bg, 0.10);
        if (_pressed) bg = overlay(bg, 0.16);
        return (bg, c.onPrimary, null);
      case AppButtonVariant.brand:
        if (!enabled) return (c.brandSoft, c.textTertiary, null);
        var bg = c.brand;
        if (_hovered) bg = overlay(bg, 0.10);
        if (_pressed) bg = overlay(bg, 0.16);
        return (bg, c.onBrand, null);
      case AppButtonVariant.secondary:
        if (!enabled) return (Colors.transparent, c.textTertiary, c.divider);
        final bg = _hovered || _pressed
            ? c.surfaceAlt
            : Colors.transparent;
        return (bg, c.textPrimary, c.border);
      case AppButtonVariant.ghost:
        if (!enabled) return (Colors.transparent, c.textTertiary, null);
        final bg = _hovered || _pressed
            ? c.brand.withValues(alpha: 0.06)
            : Colors.transparent;
        return (bg, c.brand, null);
      case AppButtonVariant.danger:
        if (!enabled) return (c.dangerSoft, c.textTertiary, null);
        var bg = c.danger;
        if (_hovered) bg = overlay(bg, 0.10);
        if (_pressed) bg = overlay(bg, 0.16);
        return (bg, Colors.white, null);
    }
  }
}

/// A square, icon-only button. Same states as [AppButton].
class AppIconButton extends StatefulWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.size = 44,
    this.tone = AppIconButtonTone.surface,
    this.selected = false,
    this.ink,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;
  final AppIconButtonTone tone;
  final bool selected;

  /// The icon's colour when it sits on a surface the theme does not own, such
  /// as the navy balance card. Without it the button takes the theme's text
  /// ink, which on a navy card in the light theme is navy on navy.
  final Color? ink;

  @override
  State<AppIconButton> createState() => _AppIconButtonState();
}

enum AppIconButtonTone { surface, plain, brand, dark }

class _AppIconButtonState extends State<AppIconButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = widget.onPressed != null;
    var (bg, fg) = switch (widget.tone) {
      AppIconButtonTone.surface => (
        widget.selected ? c.primarySoft : c.surface,
        c.textPrimary,
      ),
      AppIconButtonTone.plain => (
        _hovered ? c.surfaceAlt : Colors.transparent,
        c.textPrimary,
      ),
      AppIconButtonTone.brand => (c.brand, c.onBrand),
      AppIconButtonTone.dark => (c.primary, c.onPrimary),
    };
    if (_hovered && widget.tone != AppIconButtonTone.plain) {
      bg = Color.alphaBlend(
        (c.isDark ? Colors.white : Colors.black).withValues(alpha: 0.06),
        bg,
      );
    }
    if (_pressed) {
      bg = Color.alphaBlend(
        (c.isDark ? Colors.white : Colors.black).withValues(alpha: 0.12),
        bg,
      );
    }
    if (!enabled) fg = c.textTertiary;
    if (widget.ink != null) {
      fg = widget.ink!;
      bg = Colors.transparent;
    }

    final button = MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: Motion.fast,
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          child: Icon(
            widget.icon,
            // Icons are drawn as given: the caller picks the glyph for the
            // reading direction instead of relying on auto-mirroring.
            textDirection: TextDirection.ltr,
            size: widget.size * 0.45,
            color: fg,
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.tooltip,
      child: widget.tooltip == null
          ? button
          : Tooltip(message: widget.tooltip!, child: button),
    );
  }
}
