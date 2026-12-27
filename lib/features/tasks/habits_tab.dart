import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/format/numerals.dart';
import '../../core/format/dates.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/notifications/habit_reminders.dart';
import '../../core/notifications/reminder_scheduler.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/habit.dart';
import '../common/dialog_utils.dart';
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
    int? reminderMinutes;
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
              const SizedBox(height: Space.s),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(
                        hour: (reminderMinutes ?? 8 * 60) ~/ 60,
                        minute: (reminderMinutes ?? 8 * 60) % 60,
                      ),
                    );
                    if (!context.mounted) return;
                    setState(() {
                      reminderMinutes = picked == null
                          ? null
                          : picked.hour * 60 + picked.minute;
                    });
                  },
                  icon: const Icon(Icons.alarm, size: 18),
                  label: Text(
                    '${strings.t(L.habitReminderTime)}: '
                    '${reminderMinutes == null ? strings.t(L.habitNoReminder) : Dates.timeOfDay(reminderMinutes! ~/ 60, reminderMinutes! % 60, strings.locale.languageCode)}',
                  ),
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
    // Not dispose(): the dialog is still animating out and its field still
    // listens to the controller, which threw "used after being disposed".
    releaseControllers([name]);
    if (saved != true) return;
    if (trimmed.isEmpty || !schedule.contains('1')) {
      // The dialog refuses to close on an empty name or an empty week, so this
      // is only reachable if a caller popped it another way.
      return;
    }
    await ref
        .read(habitRepositoryProvider)
        .saveHabit(
          Habit(
            id: const Uuid().v4(),
            name: trimmed,
            schedule: schedule,
            reminderMinutes: reminderMinutes,
            createdAt: DateTime.now(),
          ),
        );
    // Not awaited: the notification plugin can take a moment, and the habit is
    // already saved on screen.
    unawaited(_syncReminders(ref, strings));
  }

  /// Hands the habit times to the operating system. A reminder that cannot be
  /// scheduled must never undo or block what the user just saved.
  Future<void> _syncReminders(WidgetRef ref, AppStrings strings) async {
    try {
      final habits = await ref
          .read(habitRepositoryProvider)
          .watchHabits()
          .first;
      await HabitReminders(const DeviceReminderScheduler()).sync(
        habits,
        message: (habit) => '${strings.t(L.habitReminderBody)} · ${habit.name}',
      );
    } catch (_) {
      // The habit is saved; the next launch tries the alarm again.
    }
  }

  /// Changes the reminder time of a habit that already exists. The dialog that
  /// adds a habit is the only other place this can be set.
  Future<void> _editReminder(
    BuildContext context,
    WidgetRef ref,
    Habit habit,
    AppStrings strings,
  ) async {
    final current = habit.reminderMinutes ?? 8 * 60;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked == null) return;
    await ref
        .read(habitRepositoryProvider)
        .saveHabit(
          Habit(
            id: habit.id,
            name: habit.name,
            schedule: habit.schedule,
            reminderMinutes: picked.hour * 60 + picked.minute,
            archived: habit.archived,
            createdAt: habit.createdAt,
          ),
        );
    unawaited(_syncReminders(ref, strings));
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
    final ar = strings.isArabic;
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
              Text(
                strings.t(L.emptyHabits),
                style: theme.textTheme.titleMedium,
              ),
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
        final minutes = habit.reminderMinutes;
        final reminderLabel = minutes == null
            ? null
            : Dates.timeOfDay(
                minutes ~/ 60,
                minutes % 60,
                strings.locale.languageCode,
              );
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
                          '${strings.t(L.streakLabel)} '
                          '${Numerals.count(summary.streak, isArabic: ar)} · '
                          '${strings.t(L.bestStreak)} '
                          '${Numerals.count(summary.bestStreak, isArabic: ar)}'
                          '${reminderLabel == null ? '' : ' · $reminderLabel'}',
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
                  IconButton(
                    tooltip: strings.t(L.habitReminderTime),
                    icon: Icon(
                      minutes == null
                          ? Icons.alarm_add_outlined
                          : Icons.alarm_on,
                      size: 18,
                    ),
                    onPressed: () =>
                        _editReminder(context, ref, habit, strings),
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
                // No spaces around the slash: "4 / 28" reads as a fraction
                // split in two, and the label is a count out of 28.
                '${strings.t(L.keptLastFourWeeks)} '
                '${Numerals.count(summary.keptDays, isArabic: ar)}'
                '/${Numerals.count(28, isArabic: ar)}',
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
