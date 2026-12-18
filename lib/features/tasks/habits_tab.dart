import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/habit.dart';
import '../common/section_card.dart';

/// Habits with a four-week heatmap and a streak, written without any guilt:
/// a missed day is just an empty square.
class HabitsTab extends ConsumerWidget {
  const HabitsTab({super.key});

  String _key(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  Future<void> addHabit(BuildContext context, WidgetRef ref) async {
    final strings = context.strings;
    final name = TextEditingController();
    var schedule = '1111111';
    var error = '';
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(strings.t(L.newHabit)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: InputDecoration(
                  labelText: strings.t(L.habitName),
                  errorText: error.isEmpty ? null : error,
                ),
              ),
              const SizedBox(height: Space.m),
              Wrap(
                spacing: 6,
                children: [
                  for (var i = 0; i < 7; i++)
                    FilterChip(
                      label: Text(strings.t(_dayKeys[i])),
                      selected: schedule[i] == '1',
                      onSelected: (selected) => setState(() {
                        final chars = schedule.split('');
                        chars[i] = selected ? '1' : '0';
                        schedule = chars.join();
                      }),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(strings.t(L.cancel)),
            ),
            FilledButton(
              // Saving used to close the dialog and then do nothing at all when
              // the name was empty or no day was picked: the button looked
              // broken. It now says what is missing and leaves the dialog open.
              onPressed: () {
                final trimmed = name.text.trim();
                if (trimmed.isEmpty) {
                  setState(() => error = strings.t(L.habitNeedsName));
                  return;
                }
                if (!schedule.contains('1')) {
                  setState(() => error = strings.t(L.habitNeedsDay));
                  return;
                }
                Navigator.of(context).pop(true);
              },
              child: Text(strings.t(L.save)),
            ),
          ],
        ),
      ),
    );
    final trimmed = name.text.trim();
    if (saved != true) {
      name.dispose();
      return;
    }
    if (trimmed.isEmpty || !schedule.contains('1')) {
      // The dialog refuses to close on an empty name or an empty week, so this
      // is only reachable if a caller popped it another way.
      name.dispose();
      return;
    }
    await ref.read(habitRepositoryProvider).saveHabit(
      Habit(
        id: const Uuid().v4(),
        name: trimmed,
        schedule: schedule,
        createdAt: DateTime.now(),
      ),
    );
    name.dispose();
  }

  static const _dayKeys = [
    'dayMon',
    'dayTue',
    'dayWed',
    'dayThu',
    'dayFri',
    'daySat',
    'daySun',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final summaries = ref.watch(habitSummariesProvider);
    final today = DateTime.now();

    if (summaries.isEmpty) {
      return Center(
        child: SectionCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.repeat, size: 40, color: theme.colorScheme.secondary),
              const SizedBox(height: Space.m),
              Text(strings.t(L.emptyHabits), style: theme.textTheme.titleMedium),
              const SizedBox(height: Space.s),
              Text(
                strings.t(L.habitNote),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: Space.m),
              FilledButton.icon(
                onPressed: () => addHabit(context, ref),
                icon: const Icon(Icons.add, size: 18),
                label: Text(strings.t(L.newHabit)),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + 112,
      ),
      itemCount: summaries.length,
      separatorBuilder: (_, _) => const SizedBox(height: Space.s),
      itemBuilder: (context, index) {
        final summary = summaries[index];
        final habit = summary.habit;
        final dueToday = habit.expectedOn(today);
        return SectionCard(
          padding: const EdgeInsets.all(Space.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          habit.name,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${strings.t(L.streakLabel)} ${summary.streak} · '
                          '${strings.t(L.bestStreak)} ${summary.bestStreak}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (dueToday)
                    FilledButton.tonalIcon(
                      onPressed: () => ref
                          .read(habitRepositoryProvider)
                          .setDone(habit.id, _key(today), !summary.doneToday),
                      icon: Icon(
                        summary.doneToday ? Icons.undo : Icons.check,
                        size: 18,
                      ),
                      label: Text(
                        summary.doneToday
                            ? strings.t(L.markDone)
                            : strings.t(L.habitDoneToday),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Space.s),
              Row(
                children: [
                  for (final done in summary.lastTwentyEightDays)
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        height: 18,
                        decoration: BoxDecoration(
                          color: done
                              ? theme.colorScheme.secondary
                              : theme.colorScheme.onSurface.withValues(
                                  alpha: 0.08,
                                ),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${strings.t(L.keptLastFourWeeks)} '
                '${summary.keptDays} / 28',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 10,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
