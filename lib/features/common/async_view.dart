import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import 'section_card.dart';

/// The three states of a screen that reads from the database.
///
/// A screen that falls back to an empty list while its read is still running,
/// or after the read failed, tells the user their data is gone. This keeps the
/// states apart: a spinner until the first rows arrive, an Arabic message with
/// a retry when the read failed, and the rows otherwise.
class AsyncGate<T> extends StatelessWidget {
  const AsyncGate({
    super.key,
    required this.value,
    required this.builder,
    this.onRetry,
  });

  final AsyncValue<T> value;
  final Widget Function(BuildContext context, T data) builder;

  /// Shown as a retry on the failure state. Omit where the caller cannot
  /// re-run the read.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (value.hasError) return LoadErrorView(onRetry: onRetry);
    if (!value.hasValue) return const LoadingView();
    return builder(context, value.value as T);
  }
}

/// A centred spinner while a screen's first rows are on their way.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.xl),
        child: Semantics(
          label: context.strings.t(L.loading),
          child: const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
        ),
      ),
    );
  }
}

/// The Arabic failure state for a screen that could not read its data.
///
/// It says what failed and offers the one action that helps: reading again.
class LoadErrorView extends StatelessWidget {
  const LoadErrorView({super.key, this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return EmptyState(
      icon: Icons.error_outline,
      title: strings.t(L.loadFailed),
      body: strings.t(L.loadFailedBody),
      action: onRetry == null
          ? null
          : OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(strings.t(L.retry)),
            ),
    );
  }
}
