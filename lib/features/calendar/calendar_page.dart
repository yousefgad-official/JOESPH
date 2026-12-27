import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/format/dates.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../design/app_button.dart';
import '../../design/app_card.dart';
import '../../design/app_list_tile.dart';
import '../../domain/models/task_item.dart';
import '../notes/note_editor_page.dart';
import '../tasks/task_editor_page.dart';
import '../../design/app_scaffold.dart';
import '../../design/app_states.dart';
import '../../domain/models/calendar_event.dart';
import 'event_editor_page.dart';

/// The calendar screen: a month you can read at a glance, and the agenda of the
/// day you picked underneath it.
class CalendarPage extends ConsumerWidget {
  const CalendarPage({super.key, this.onOpenMore});

  final VoidCallback? onOpenMore;

  /// The task a projected calendar row stands for, or null when the task has
  /// gone since the row was built.
  TaskItem? _taskOf(CalendarEvent row, WidgetRef ref) {
    final id = row.id.substring(taskReminderPrefix.length);
    final tasks = ref.read(boardTasksProvider).value ?? const <TaskItem>[];
    for (final task in tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings;
    final ar = s.isArabic;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final locale = s.locale.languageCode;

    final now = ref.watch(todayProvider);
    final month = ref.watch(calendarMonthProvider);
    final selected = ref.watch(selectedDayProvider);
    final monthEvents =
        ref.watch(monthEventsProvider).value ?? const <CalendarEvent>[];

    final dayEvents = monthEvents.where((e) => e.isOn(selected)).toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));

    return AppPage(
      header: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t(S.calTitle), style: text.headlineMedium),
                const SizedBox(height: 2),
                Text(
                  Numerals.of(Dates.monthYear(month, locale), isArabic: ar),
                  style: text.bodySmall?.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
          AppButton(
            label: s.t(S.calToday),
            variant: AppButtonVariant.secondary,
            size: AppButtonSize.sm,
            onPressed: () {
              ref.read(selectedDayProvider.notifier).set(now);
              ref.read(calendarMonthProvider.notifier).set(now);
            },
          ),
          if (onOpenMore != null) ...[
            const SizedBox(width: Space.s),
            AppIconButton(
              icon: Icons.grid_view_rounded,
              tone: AppIconButtonTone.surface,
              tooltip: s.t(S.moreTitle),
              onPressed: onOpenMore,
            ),
          ],
        ],
      ),
      children: [
        _MonthCard(
          month: month,
          selected: selected,
          today: now,
          events: monthEvents,
          onPickDay: (day) {
            ref.read(selectedDayProvider.notifier).set(day);
            if (day.month != month.month || day.year != month.year) {
              ref.read(calendarMonthProvider.notifier).set(day);
            }
          },
          onShiftMonth: (delta) => ref
              .read(calendarMonthProvider.notifier)
              .set(DateTime(month.year, month.month + delta)),
        ),
        const SizedBox(height: Space.xxl),
        AppSectionHeader(
          title:
              '${s.t(S.calEventsOn)} '
              '${Numerals.of(Dates.dayMonth(selected, locale), isArabic: ar)}',
          actionLabel: s.t(S.calNewEvent),
          onAction: () => _openEditor(context, selected),
        ),
        const SizedBox(height: Space.m),
        if (dayEvents.isEmpty)
          AppCard(
            child: AppEmptyState(
              icon: Icons.event_available_outlined,
              title: s.t(S.calNoEvents),
              message: s.t(S.calNoEventsBody),
              compact: true,
              actionLabel: s.t(S.calNewEvent),
              onAction: () => _openEditor(context, selected),
            ),
          )
        else
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: Space.xs),
            child: Column(
              children: [
                for (var i = 0; i < dayEvents.length; i++) ...[
                  if (i > 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.l),
                      child: Divider(color: c.divider, height: 1),
                    ),
                  _EventRow(
                    event: dayEvents[i],
                    index: i,
                    // A row that came from a task opens the task, not an event
                    // that does not exist under that id.
                    onTap: () async {
                      final row = dayEvents[i];
                      if (row.id.startsWith(noteReminderPrefix)) {
                        final note = await ref
                            .read(noteRepositoryProvider)
                            .findById(
                              row.id.substring(noteReminderPrefix.length),
                            );
                        if (note == null || !context.mounted) return;
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => NoteEditorPage(note: note),
                          ),
                        );
                        return;
                      }
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => row.id.startsWith(taskReminderPrefix)
                              ? TaskEditorPage(task: _taskOf(row, ref))
                              : EventEditorPage(event: row),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: Space.l),
        AppButton(
          label: s.t(S.calNewEvent),
          icon: Icons.add_rounded,
          expanded: true,
          variant: AppButtonVariant.secondary,
          onPressed: () => _openEditor(context, selected),
        ),
      ],
    );
  }

  void _openEditor(BuildContext context, DateTime day) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => EventEditorPage(initialDay: day)),
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({
    required this.month,
    required this.selected,
    required this.today,
    required this.events,
    required this.onPickDay,
    required this.onShiftMonth,
  });

  final DateTime month;
  final DateTime selected;
  final DateTime today;
  final List<CalendarEvent> events;
  final ValueChanged<DateTime> onPickDay;
  final ValueChanged<int> onShiftMonth;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final ar = s.isArabic;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final rtl = Directionality.of(context) == TextDirection.rtl;

    final weekdays = s.t(S.calWeekdays).split(' ');
    final firstOfMonth = DateTime(month.year, month.month, 1);
    final first = Dates.startOfWeek(firstOfMonth);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    // How many cells the grid needs, counted from integers: the offset of the
    // first day inside its week plus the days of the month.
    final offset = firstOfMonth.difference(first).inDays;
    final weeks = ((offset + daysInMonth) / 7).ceil();
    final cellCount = weeks * 7;
    final days = [
      for (var i = 0; i < cellCount; i++) first.add(Duration(days: i)),
    ];

    return AppCard(
      padding: const EdgeInsets.fromLTRB(Space.m, Space.m, Space.m, Space.l),
      child: Column(
        children: [
          Row(
            children: [
              AppIconButton(
                icon: rtl
                    ? Icons.chevron_right_rounded
                    : Icons.chevron_left_rounded,
                tone: AppIconButtonTone.plain,
                tooltip: Dates.monthShort(
                  DateTime(month.year, month.month - 1),
                  s.locale.languageCode,
                ),
                onPressed: () => onShiftMonth(-1),
              ),
              Expanded(
                child: Text(
                  Numerals.of(
                    Dates.monthYear(month, s.locale.languageCode),
                    isArabic: ar,
                  ),
                  textAlign: TextAlign.center,
                  style: text.titleSmall,
                ),
              ),
              AppIconButton(
                icon: rtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                tone: AppIconButtonTone.plain,
                tooltip: Dates.monthShort(
                  DateTime(month.year, month.month + 1),
                  s.locale.languageCode,
                ),
                onPressed: () => onShiftMonth(1),
              ),
            ],
          ),
          const SizedBox(height: Space.s),
          Row(
            children: [
              for (final label in weekdays)
                Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: text.labelSmall?.copyWith(
                        color: c.textTertiary,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: Space.s),
          for (var week = 0; week < weeks; week++)
            Row(
              children: [
                for (var index = 0; index < 7; index++)
                  Expanded(
                    child: _DayCell(
                      day: days[week * 7 + index],
                      month: month,
                      selected: selected,
                      today: today,
                      events: events,
                      onTap: onPickDay,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.month,
    required this.selected,
    required this.today,
    required this.events,
    required this.onTap,
  });

  final DateTime day;
  final DateTime month;
  final DateTime selected;
  final DateTime today;
  final List<CalendarEvent> events;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final c = context.colors;
    final text = Theme.of(context).textTheme;

    final inMonth = day.month == month.month && day.year == month.year;
    final isToday =
        day.year == today.year &&
        day.month == today.month &&
        day.day == today.day;
    final isSelected =
        day.year == selected.year &&
        day.month == selected.month &&
        day.day == selected.day;
    final hasEvents = events.any((e) => e.isOn(day));

    final background = isToday
        ? c.primary
        : isSelected
        ? c.brandSoft
        : Colors.transparent;
    // A day outside the month is still a date the user can tap, so it is drawn
    // in the tertiary ink at full strength: at 55% it read 2.23:1 on white,
    // and nothing lighter than the ink itself clears 4.5:1.
    final foreground = isToday
        ? c.onPrimary
        : !inMonth
        ? c.textTertiary
        : c.textPrimary;

    return Semantics(
      button: true,
      selected: isSelected,
      label: Numerals.of('${day.day}', isArabic: s.isArabic),
      child: GestureDetector(
        onTap: () => onTap(day),
        behavior: HitTestBehavior.opaque,
        // Material's minimum touch target is 48: the cell was 44 high and
        // passed WCAG's 44 but not Material's, and a day cell is the control
        // this screen is made of. The width is the month's own arithmetic
        // (seven columns across the phone), so only the height moves.
        child: SizedBox(
          height: 48,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: background,
                  shape: BoxShape.circle,
                  border: isSelected && !isToday
                      ? Border.all(color: c.brand.withValues(alpha: 0.4))
                      : null,
                ),
                child: Text(
                  Numerals.count(day.day, isArabic: s.isArabic),
                  style: text.bodyMedium?.copyWith(
                    color: foreground,
                    fontWeight: isToday || isSelected
                        ? FontWeight.w700
                        : FontWeight.w400,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: hasEvents
                      ? (isToday ? c.onPrimary : c.accentInk)
                      : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({
    required this.event,
    required this.index,
    required this.onTap,
  });

  final CalendarEvent event;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final palette = c.chartPalette;
    final tone = palette[index % palette.length];

    return AppListTile(
      leading: SizedBox(
        width: 52,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              event.allDay
                  ? s.t(S.calAllDay)
                  : Numerals.of(
                      Dates.time(event.startsAt, 'en').substring(0, 5),
                      isArabic: s.isArabic,
                    ),
              style: text.titleSmall?.copyWith(fontSize: 13),
            ),
            if (!event.allDay)
              Text(
                Numerals.of(
                  Dates.time(event.endsAt, 'en').substring(0, 5),
                  isArabic: s.isArabic,
                ),
                style: text.labelSmall?.copyWith(
                  color: c.textTertiary,
                  letterSpacing: 0,
                ),
              ),
          ],
        ),
      ),
      title: event.title,
      subtitle: event.location,
      trailing: Container(
        width: 4,
        height: 30,
        decoration: BoxDecoration(
          color: tone,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      onTap: onTap,
    );
  }
}
