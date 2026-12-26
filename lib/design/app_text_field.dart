import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/tokens.dart';

/// A labelled input. The label sits above the field, so the field itself can be
/// a plain rounded well; errors and helpers take the line under it, which means
/// the layout never jumps when a message appears.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.helper,
    this.errorText,
    this.success = false,
    this.prefixIcon,
    this.suffix,
    this.keyboardType,
    this.maxLines = 1,
    this.minLines,
    this.obscure = false,
    this.enabled = true,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.textInputAction,
    this.required = false,
    this.counter,
    this.showLabel = true,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? helper;
  final String? errorText;
  final bool success;
  final IconData? prefixIcon;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? minLines;
  final bool obscure;
  final bool enabled;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  final bool required;
  final String? counter;
  final bool showLabel;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late final FocusNode _node = widget.focusNode ?? FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _node.addListener(_onFocus);
  }

  void _onFocus() {
    if (mounted) setState(() => _focused = _node.hasFocus);
  }

  @override
  void dispose() {
    _node.removeListener(_onFocus);
    if (widget.focusNode == null) _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final hasError = widget.errorText != null;

    final borderColor = hasError
        ? c.danger
        : widget.success
        ? c.success
        : _focused
        ? c.brand
        // The field draws its own border, so the theme's enabledBorder never
        // reaches it: this is where the 12 fields get their ring.
        : c.controlStroke;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // The label gives way before the row does: an Arabic label with a
            // latin parenthetical is wider than a phone, and the row used to
            // overflow instead of shortening it.
            if (widget.showLabel)
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelMedium?.copyWith(
                    color: widget.enabled ? c.textSecondary : c.textTertiary,
                  ),
                ),
              ),
            if (widget.required)
              Text(
                ' *',
                style: text.labelMedium?.copyWith(color: c.danger),
              ),
            const Spacer(),
            if (widget.counter != null)
              Text(
                widget.counter!,
                style: text.bodySmall?.copyWith(color: c.textTertiary),
              ),
          ],
        ),
        const SizedBox(height: Space.s),
        AnimatedContainer(
          duration: Motion.fast,
          decoration: BoxDecoration(
            color: widget.enabled ? c.surfaceAlt : c.surfaceAlt.withValues(
              alpha: 0.5,
            ),
            borderRadius: Radii.fieldBorder,
            border: Border.all(
              color: borderColor,
              width: _focused || hasError ? 1.6 : 1,
            ),
            boxShadow: _focused && !hasError
                ? [
                    BoxShadow(
                      color: c.brand.withValues(alpha: 0.12),
                      blurRadius: 0,
                      spreadRadius: 3,
                    ),
                  ]
                : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (widget.prefixIcon != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: Space.m),
                  child: Icon(
                    widget.prefixIcon,
                    size: 19,
                    color: _focused ? c.brand : c.textTertiary,
                  ),
                ),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _node,
                  enabled: widget.enabled,
                  obscureText: widget.obscure,
                  keyboardType: widget.keyboardType,
                  maxLines: widget.obscure ? 1 : widget.maxLines,
                  minLines: widget.minLines,
                  autofocus: widget.autofocus,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  textInputAction: widget.textInputAction,
                  style: text.bodyLarge?.copyWith(
                    color: widget.enabled ? c.textPrimary : c.textTertiary,
                  ),
                  cursorColor: c.brand,
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    hintText: widget.hint,
                    hintStyle: text.bodyLarge?.copyWith(
                      color: c.textTertiary,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: Space.m,
                      vertical: Space.m,
                    ),
                  ),
                ),
              ),
              if (widget.suffix != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: Space.s),
                  child: widget.suffix,
                ),
              if (widget.success && !hasError)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: Space.m),
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: c.success,
                  ),
                ),
            ],
          ),
        ),
        if (hasError || widget.helper != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              if (hasError) ...[
                Icon(
                  Icons.error_outline_rounded,
                  size: 14,
                  color: c.danger,
                ),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  hasError ? widget.errorText! : widget.helper!,
                  style: text.bodySmall?.copyWith(
                    color: hasError ? c.danger : c.textTertiary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
