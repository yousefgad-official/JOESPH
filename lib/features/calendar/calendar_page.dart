import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/format/dates.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/calendar_event.dart';
import '../common/page_scaffold.dart';
import '../common/section_card.dart';
import 'event_editor_page.dart';

/// Egypt starts the week on Saturday.
const int _weekStartWeekday = DateTime.saturday;

class CalendarPage extends ConsumerWidget {
  const CalendarPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final month = ref.watch(calendarMonthProvider);
    final selected = ref.watch(selectedDayProvider);
    final events = ref.watch(monthEventsProvider).value ?? const <CalendarEvent>[];
    final locale = strings.locale.languageCode;
    final today = Dates.startOfDay(ref.watch(todayProvider));

    final dayEvents = events.where((event) => event.isOn(selected)).toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));

    return PageScaffold(
      title: strings.t('calendar'),
      subtitle: Dates.monthYear(month, locale),
      actions: [
        FilledButton.icon(
          onPressed: () => openEventEditor(context, initialDay: selected),
          icon: const Icon(Icons.add, size: 18),
          label: Text(strings.t('newEvent')),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.only(bottom: Space.xxl + Space.xl),
        children: [
          Row(
            children: [
              IconButton(
                tooltip: strings.t('back'),
                onPressed: () => ref
                    .read(calendarMonthProvider.notifier)
                    .set(DateTime(month.year, month.month - 1)),
                icon: Icon(
                  Directionality.of(context) == TextDirection.rtl
                      ? Icons.chevron_right
                      : Icons.chevron_left,
                ),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    Dates.monthYear(month, locale),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ),
              IconButton(
                tooltip: strings.t('next'),
                onPressed: () => ref
                    .read(calendarMonthProvider.notifier)
                    .set(DateTime(month.year, month.month + 1)),
                icon: Icon(
                  Directionality.of(context) == TextDirection.rtl
                      ? Icons.chevron_left
                      : Icons.chevron_right,
                ),
              ),
              TextButton(
                onPressed: () {
                  ref.read(calendarMonthProvider.notifier).set(today);
                  ref.read(selectedDayProvider.notifier).set(today);
                },
                child: Text(strings.t('today')),
              ),
            ],
          ),
          const SizedBox(height: Space.s),
          SectionCard(
            padding: const EdgeInsets.all(Space.m),
            child: Column(
              children: [
                Row(
                  children: [
                    for (final label in _weekdayLabels(strings))
                      Expanded(
                        child: Center(
                          child: Text(
                            label,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: Space.s),
                _MonthGrid(
                  month: month,
                  selected: selected,
                  today: today,
                  events: events,
                  onSelect: (day) =>
                      ref.read(selectedDayProvider.notifier).set(day),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.l),
          SectionCard(
            title:
                '${strings.t('agenda')} · ${Dates.dayMonth(selected, locale)}',
            child: dayEvents.isEmpty
                ? SizedBox(
                    height: 150,
                    child: EmptyState(
                      icon: Icons.event_available_outlined,
                      title: strings.t('emptyDay'),
                      body: strings.t('newEvent'),
                      action: FilledButton.icon(
                        onPressed: () =>
                            openEventEditor(context, initialDay: selected),
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(strings.t('newEvent')),
                      ),
                    ),
                  )
                : Column(
                    children: [
                      for (final event in dayEvents)
                        _EventRow(
                          event: event,
                          onTap: () => openEventEditor(context, event: event),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  List<String> _weekdayLabels(AppStrings strings) {
    const ar = [
      'السبت',
      'الأحد',
      'الاثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
    ];
    const en = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
    return strings.locale.languageCode == 'ar' ? ar : en;
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.selected,
    required this.today,
    required this.events,
    required this.onSelect,
  });

  final DateTime month;
  final DateTime selected;
  final DateTime today;
  final List<CalendarEvent> events;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final first = DateTime(month.year, month.month);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leading = (first.weekday - _weekStartWeekday) % 7;
    final rows = ((leading + daysInMonth) / 7).ceil();

    return Column(
      children: [
        for (var row = 0; row < rows; row++)
          Row(
            children: [
              for (var column = 0; column < 7; column++)
                Expanded(
                  child: _buildCell(context, theme, row * 7 + column - leading),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildCell(BuildContext context, ThemeData theme, int dayOffset) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    if (dayOffset < 0 || dayOffset >= daysInMonth) {
      return const SizedBox(height: 44);
    }
    final day = DateTime(month.year, month.month, dayOffset + 1);
    final isSelected = Dates.startOfDay(day) == selected;
    final isToday = day == today;
    final hasEvents = events.any((event) => event.isOn(day));
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.all(2),
      child: InkWell(
        onTap: () => onSelect(day),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            color: isSelected ? theme.colorScheme.secondary : null,
            borderRadius: BorderRadius.circular(10),
            border: isToday && !isSelected
                ? Border.all(color: theme.colorScheme.secondary, width: 1.2)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${day.day}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: isSelected || isToday
                      ? FontWeight.w800
                      : FontWeight.w500,
                  color: isSelected
                      ? theme.colorScheme.onSecondary
                      : theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              if (hasEvents)
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? theme.colorScheme.onSecondary.withValues(alpha: 0.65)
                        : colors.gold,
                    shape: BoxShape.circle,
                  ),
                )
              else
                const SizedBox(height: 5),
            ],
          ),
        ),
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event, required this.onTap});

  final CalendarEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.strings;
    return InkWell(
      onTap: onTap,
      borderRadius: Radii.cardBorder,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s,
          vertical: Space.m,
        ),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.allDay
                      ? strings.t('today')
                      : Dates.time(event.startsAt, 'en'),
                  textDirection: TextDirection.ltr,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.secondary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (!event.allDay)
                  Text(
                    Dates.time(event.endsAt, 'en'),
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 10,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: Space.l),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (event.location != null)
                    Text(
                      event.location!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            if (event.reminderMinutesBefore != null)
              Icon(
                Icons.notifications_active_outlined,
                size: 15,
                color: theme.colorScheme.onSurfaceVariant,
              ),
          ],
        ),
      ),
    );
  }
}
