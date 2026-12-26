import 'dart:async';

import 'package:material_ui/material_ui.dart';

OverlayEntry? _currentToast;
Timer? _currentTimer;

/// One confirmation style for the whole app: a small pill that hugs its text,
/// centred in the gap above the navigation bar, gone after two seconds. It is
/// not a SnackBar, so it can never stretch across the screen or cover a card.
void showToast(BuildContext context, String message) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  _dismissCurrentToast();

  final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
  final entry = OverlayEntry(
    builder: (overlayContext) {
      final theme = Theme.of(overlayContext);
      return Positioned(
        left: 0,
        right: 0,
        bottom: bottomInset + 84,
        child: IgnorePointer(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.inverseSurface,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onInverseSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  overlay.insert(entry);
  _currentToast = entry;
  _currentTimer = Timer(const Duration(seconds: 2), _dismissCurrentToast);
}

void _dismissCurrentToast() {
  _currentTimer?.cancel();
  _currentTimer = null;
  _currentToast?.remove();
  _currentToast = null;
}
