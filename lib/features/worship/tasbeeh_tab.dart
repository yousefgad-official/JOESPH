import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/format/dates.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/tasbeeh.dart';
import '../common/dialog_utils.dart';
import '../common/section_card.dart';
import '../common/toast.dart';

/// The tasbeeh counter: one big target you tap, with a target you choose and a
/// lifetime total that survives restarts.
class TasbeehTab extends ConsumerWidget {
  const TasbeehTab({super.key});

  static const _presets = [33, 100, 500, 1000];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final state =
        ref.watch(tasbeehProvider).value ?? const TasbeehState.initial();
    final sessions = ref.watch(tasbeehSessionsProvider).value ?? const [];

    Future<void> count() async {
      // Not every platform has haptics; a missing one must not stop the count.
      try {
        await HapticFeedback.selectionClick();
      } catch (_) {
        // ignored on purpose
      }
      final next = await ref.read(worshipRepositoryProvider).incrementTasbeeh();
      if (next.lifetime > state.lifetime && next.count == 0) {
        if (context.mounted) {
          showToast(context, strings.t(L.completedToday));
        }
      }
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: Space.xxl + Space.xl),
      children: [
        const SizedBox(height: Space.s),
        Center(
          child: GestureDetector(
            onTap: count,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.surfaceContainerLow,
                border: Border.all(
                  color: theme.colorScheme.secondary,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.secondary.withValues(alpha: 0.12),
                    blurRadius: 26,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    // A counter the user stares at: the number reads in the
                    // screen's own digits, like every other number in the app.
                    Numerals.of('${state.count}', isArabic: strings.isArabic),
                    style: theme.textTheme.displayMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 64,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    '${strings.t(L.tasbeehTarget)} '
                    '${Numerals.of('${state.target}', isArabic: strings.isArabic)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: Space.s),
                  Text(
                    strings.t(L.tapToCount),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: Space.l),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: Space.s,
          runSpacing: Space.xs,
          children: [
            for (final preset in _presets)
              ChoiceChip(
                label: Text(Numerals.of('$preset', isArabic: strings.isArabic)),
                selected: state.target == preset,
                onSelected: (_) =>
                    ref.read(worshipRepositoryProvider).setTarget(preset),
              ),
            ActionChip(
              avatar: const Icon(Icons.tune, size: 16),
              label: Text(strings.t(L.customTarget)),
              onPressed: () async {
                final target = await _askTarget(context, strings, state.target);
                if (target != null) {
                  await ref.read(worshipRepositoryProvider).setTarget(target);
                }
              },
            ),
          ],
        ),
        const SizedBox(height: Space.l),
        SectionCard(
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    // The two numbers side by side, each with its own name:
                    // the circle counts this round, the total counts every
                    // round since the counter was first used. Unnamed, the two
                    // read as one number disagreeing with itself.
                    Expanded(
                      child: _Figure(
                        label: strings.t(L.tasbeehThisRound),
                        value: state.count,
                        isArabic: strings.isArabic,
                      ),
                    ),
                    Expanded(
                      child: _Figure(
                        label: strings.t(L.lifetimeTotal),
                        value: state.lifetime,
                        isArabic: strings.isArabic,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.s),
              OutlinedButton.icon(
                onPressed: () => _reset(context, ref, state),
                icon: const Icon(Icons.restart_alt, size: 18),
                label: Text(strings.t(L.tasbeehReset)),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.m),
        SectionCard(
          title: strings.t(L.sessionsTitle),
          child: sessions.isEmpty
              ? Text(
                  strings.t(L.noSessions),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              : Column(
                  children: [
                    for (final session in sessions)
                      Padding(
                        padding: const EdgeInsets.only(bottom: Space.s),
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle_outline,
                              size: 18,
                              color: theme.colorScheme.secondary,
                            ),
                            const SizedBox(width: Space.s),
                            Expanded(
                              child: Text(
                                '${strings.t(L.sessionTarget)} ${session.target}',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                            Text(
                              Dates.fullDate(session.finishedAt, 'ar'),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 11,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  /// Clears the counter after a short question: the counts of the round are
  /// written into the sessions first, so nothing the user did disappears
  /// without a trace, and the screen updates from the same stream the circle
  /// reads.
  Future<void> _reset(
    BuildContext context,
    WidgetRef ref,
    TasbeehState state,
  ) async {
    final strings = context.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.t(L.tasbeehReset)),
        content: Text(
          state.count > 0
              ? strings.t(L.tasbeehResetBody)
              : strings.t(L.tasbeehResetEmptyBody),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.t(L.cancel)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.t(L.tasbeehReset)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(worshipRepositoryProvider).resetTasbeeh();
    if (context.mounted) showToast(context, strings.t(L.tasbeehResetDone));
  }

  Future<int?> _askTarget(
    BuildContext context,
    AppStrings strings,
    int current,
  ) {
    final controller = TextEditingController(text: '$current');
    // Nothing disposed this one: every time the dialog opened it leaked a
    // controller and the listener behind it.
    return showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.t(L.customTarget)),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(labelText: strings.t(L.tasbeehTarget)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(strings.t(L.cancel)),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              Navigator.of(context).pop(
                value == null || value <= 0 ? null : value.clamp(1, 100000),
              );
            },
            child: Text(strings.t(L.save)),
          ),
        ],
      ),
    ).whenComplete(() => releaseControllers([controller]));
  }
}

/// One number with the name that says what it counts.
class _Figure extends StatelessWidget {
  const _Figure({
    required this.label,
    required this.value,
    required this.isArabic,
  });

  final String label;
  final int value;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          Numerals.of('$value', isArabic: isArabic),
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
