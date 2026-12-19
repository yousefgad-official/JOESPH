import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/format/dates.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/prayer/prayer_times.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../domain/calendar_view.dart';
import '../../domain/models/app_settings.dart';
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
    final locale = strings.locale.languageCode;
    final mode = ref.watch(calendarViewProvider);
    final month = ref.watch(calendarMonthProvider);
    final selected = ref.watch(selectedDayProvider);
    final today = Dates.startOfDay(ref.watch(todayProvider));
    final events =
        ref.watch(calendarRangeEventsProvider).value ?? const <CalendarEvent>[];
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final hijriSuffix = settings.calendarHijri
        ? ' · ${Numerals.of(toHijri(selected).label, isArabic: AppStrings.of(context).isArabic)}'
        : '';

    final dayEvents = _eventsOn(events, selected);
    final weekStart = Dates.startOfWeek(selected);

    return PageScaffold(
      title: strings.t('calendar'),
      subtitle: '${_subtitle(mode, month, selected, locale)}$hijriSuffix',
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
          _StepHeader(
            label: '${_subtitle(mode, month, selected, locale)}$hijriSuffix',
            onBack: () => _step(ref, mode, selected, -1),
            onForward: () => _step(ref, mode, selected, 1),
            onToday: () {
              ref.read(calendarMonthProvider.notifier).set(today);
              ref.read(selectedDayProvider.notifier).set(today);
            },
          ),
          // The date carries a Hijri suffix here, so the caveat travels with
          // it: this is an arithmetic calendar, not the announced one.
          if (settings.calendarHijri)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s),
              child: Text(
                strings.t(L.hijriNote),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: Space.s),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final entry in <CalendarViewMode, String>{
                  CalendarViewMode.day: L.viewDay,
                  CalendarViewMode.week: L.viewWeek,
                  CalendarViewMode.month: L.viewMonth,
                  CalendarViewMode.year: L.viewYear,
                }.entries) ...[
                  ChoiceChip(
                    label: Text(strings.t(entry.value)),
                    selected: mode == entry.key,
                    onSelected: (_) =>
                        ref.read(calendarViewProvider.notifier).set(entry.key),
                  ),
                  const SizedBox(width: Space.xs),
                ],
              ],
            ),
          ),
          const SizedBox(height: Space.m),
          if (mode == CalendarViewMode.day)
            SectionCard(
              title:
                  '${strings.t('agenda')} · ${Dates.dayMonth(selected, locale)}',
              child: _DayTimeline(
                day: selected,
                events: dayEvents,
                onTapEvent: (event) =>
                    openEventEditor(context, event: event),
                onAdd: () => openEventEditor(context, initialDay: selected),
              ),
            )
          else if (mode == CalendarViewMode.week)
            SectionCard(
              title: '${Dates.dayMonth(weekStart, locale)} · '
                  '${Dates.dayMonth(weekStart.add(const Duration(days: 6)), locale)}',
              child: Column(
                children: [
                  for (var index = 0; index < 7; index++)
                    _WeekRow(
                      day: weekStart.add(Duration(days: index)),
                      events: _eventsOn(
                        events,
                        weekStart.add(Duration(days: index)),
                      ),
                      isToday:
                          weekStart.add(Duration(days: index)) == today,
                      isSelected:
                          weekStart.add(Duration(days: index)) == selected,
                      onTap: () {
                        ref
                            .read(selectedDayProvider.notifier)
                            .set(weekStart.add(Duration(days: index)));
                        ref
                            .read(calendarViewProvider.notifier)
                            .set(CalendarViewMode.day);
                      },
                    ),
                ],
              ),
            )
          else if (mode == CalendarViewMode.year)
            SectionCard(
              title: '${month.year}',
              child: _YearGrid(
                year: month.year,
                selected: month,
                events: events,
                onPick: (picked) {
                  ref.read(calendarMonthProvider.notifier).set(picked);
                  ref
                      .read(calendarViewProvider.notifier)
                      .set(CalendarViewMode.month);
                },
              ),
            )
          else ...[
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
                            onTap: () =>
                                openEventEditor(context, event: event),
                          ),
                      ],
                    ),
            ),
          ],
        ],
      ),
    );
  }

  /// One arrow moves by exactly what the view is showing: a day, a week, a
  /// month or a year.
  void _step(WidgetRef ref, CalendarViewMode mode, DateTime selected, int step) {
    switch (mode) {
      case CalendarViewMode.day:
        final next = selected.add(Duration(days: step));
        ref.read(selectedDayProvider.notifier).set(next);
        ref.read(calendarMonthProvider.notifier).set(next);
      case CalendarViewMode.week:
        final next = Dates.startOfWeek(selected).add(
          Duration(days: 7 * step),
        );
        ref.read(selectedDayProvider.notifier).set(next);
        ref.read(calendarMonthProvider.notifier).set(next);
      case CalendarViewMode.month:
        final month = ref.read(calendarMonthProvider);
        final next = DateTime(month.year, month.month + step);
        ref.read(calendarMonthProvider.notifier).set(next);
        ref.read(selectedDayProvider.notifier).set(next);
      case CalendarViewMode.year:
        final month = ref.read(calendarMonthProvider);
        final next = DateTime(month.year + step, month.month);
        ref.read(calendarMonthProvider.notifier).set(next);
        ref.read(selectedDayProvider.notifier).set(next);
    }
  }

  String _subtitle(
    CalendarViewMode mode,
    DateTime month,
    DateTime selected,
    String locale,
  ) {
    return switch (mode) {
      CalendarViewMode.day => Dates.fullDate(selected, locale),
      CalendarViewMode.week => '${Dates.dayMonth(selected, locale)} · '
          '${Dates.monthYear(selected, locale)}',
      CalendarViewMode.month => Dates.monthYear(month, locale),
      CalendarViewMode.year => '${month.year}',
    };
  }

  static List<CalendarEvent> _eventsOn(List<CalendarEvent> events, DateTime day) {
    final key = Dates.startOfDay(day);
    return events.where((event) => event.isOn(key)).toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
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

/// The row of arrows, the current period and the jump back to today.
class _StepHeader extends StatelessWidget {
  const _StepHeader({
    required this.label,
    required this.onBack,
    required this.onForward,
    required this.onToday,
  });

  final String label;
  final VoidCallback onBack;
  final VoidCallback onForward;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.strings;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Row(
      children: [
        IconButton(
          tooltip: strings.t('back'),
          onPressed: onBack,
          icon: Icon(isRtl ? Icons.chevron_right : Icons.chevron_left),
        ),
        Expanded(
          child: Center(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
          ),
        ),
        IconButton(
          tooltip: strings.t(L.next),
          onPressed: onForward,
          icon: Icon(isRtl ? Icons.chevron_left : Icons.chevron_right),
        ),
        TextButton(
          onPressed: onToday,
          child: Text(strings.t('today')),
        ),
      ],
    );
  }
}

/// A whole day as an hour timeline, so a gap between two appointments is
/// visible instead of implied.
class _DayTimeline extends StatelessWidget {
  const _DayTimeline({
    required this.day,
    required this.events,
    required this.onTapEvent,
    required this.onAdd,
  });

  final DateTime day;
  final List<CalendarEvent> events;
  final ValueChanged<CalendarEvent> onTapEvent;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.strings;
    final allDay = events.where((event) => event.allDay).toList();
    if (events.isEmpty) {
      return SizedBox(
        height: 150,
        child: EmptyState(
          icon: Icons.event_available_outlined,
          title: strings.t('emptyDay'),
          body: strings.t('newEvent'),
          action: FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add, size: 18),
            label: Text(strings.t('newEvent')),
          ),
        ),
      );
    }
    return Column(
      children: [
        if (allDay.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s),
            child: Column(
              children: [
                for (final event in allDay)
                  _EventChip(
                    event: event,
                    onTap: () => onTapEvent(event),
                  ),
              ],
            ),
          ),
        for (var hour = 0; hour < 24; hour++)
          Container(
            constraints: const BoxConstraints(minHeight: 42),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: theme.colorScheme.outline.withValues(alpha: 0.12),
                ),
              ),
            ),
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 52,
                  child: Text(
                    Numerals.of(
                      '${hour.toString().padLeft(2, '0')}:00',
                      isArabic: AppStrings.of(context).isArabic,
                    ),
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: Space.s),
                Expanded(
                  child: Column(
                    children: [
                      for (final event in events.where(
                        (item) => !item.allDay && item.startsAt.hour == hour,
                      ))
                        _EventChip(
                          event: event,
                          onTap: () => onTapEvent(event),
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
}

class _EventChip extends StatelessWidget {
  const _EventChip({required this.event, required this.onTap});

  final CalendarEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: Radii.cardBorder,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: Space.s,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.secondary.withValues(alpha: 0.16),
            borderRadius: Radii.cardBorder,
          ),
          child: Text(
            event.allDay
                ? event.title
                : '${Dates.time(event.startsAt, 'en')} · ${event.title}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// One row of the week view: the day on one side, what is on it on the other.
class _WeekRow extends StatelessWidget {
  const _WeekRow({
    required this.day,
    required this.events,
    required this.isToday,
    required this.isSelected,
    required this.onTap,
  });

  final DateTime day;
  final List<CalendarEvent> events;
  final bool isToday;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.strings;
    final locale = strings.locale.languageCode;
    return InkWell(
      onTap: onTap,
      borderRadius: Radii.cardBorder,
      child: Container(
        margin: const EdgeInsets.only(bottom: Space.xs),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s,
          vertical: Space.s,
        ),
        decoration: BoxDecoration(
          borderRadius: Radii.cardBorder,
          color: isSelected
              ? theme.colorScheme.secondary.withValues(alpha: 0.14)
              : null,
          border: Border.all(
            color: isToday
                ? theme.colorScheme.secondary
                : theme.colorScheme.outline.withValues(alpha: 0.18),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 56,
              child: Column(
                children: [
                  Text(
                    _shortWeekday(day, locale),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 10,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    Numerals.count(
                      day.day,
                      isArabic: AppStrings.of(context).isArabic,
                    ),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.s),
            Expanded(
              child: events.isEmpty
                  ? Text(
                      strings.t('emptyDay'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final event in events)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Text(
                              event.allDay
                                  ? event.title
                                  : '${Dates.time(event.startsAt, 'en')} · '
                                        '${event.title}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _shortWeekday(DateTime day, String locale) {
    const ar = ['سبت', 'أحد', 'اثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة'];
    const en = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
    final index = (day.weekday - DateTime.saturday) % 7;
    return locale == 'ar' ? ar[index] : en[index];
  }
}

/// Twelve small month cards, each showing how many events it holds.
class _YearGrid extends StatelessWidget {
  const _YearGrid({
    required this.year,
    required this.selected,
    required this.events,
    required this.onPick,
  });

  final int year;
  final DateTime selected;
  final List<CalendarEvent> events;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.strings;
    final locale = strings.locale.languageCode;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 420 ? 3 : 4;
        final gap = Space.s;
        final width =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var month = 1; month <= 12; month++)
              SizedBox(
                width: width,
                child: InkWell(
                  onTap: () => onPick(DateTime(year, month)),
                  borderRadius: Radii.cardBorder,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.xs,
                      vertical: Space.s,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: Radii.cardBorder,
                      color: selected.month == month && selected.year == year
                          ? theme.colorScheme.secondary.withValues(alpha: 0.14)
                          : null,
                      border: Border.all(
                        color: theme.colorScheme.outline.withValues(
                          alpha: 0.18,
                        ),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          Dates.monthShort(DateTime(year, month), locale),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          Numerals.count(
                            _countFor(year, month),
                            isArabic: AppStrings.of(context).isArabic,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 10,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  int _countFor(int year, int month) {
    return events
        .where(
          (event) =>
              event.startsAt.year == year && event.startsAt.month == month,
        )
        .length;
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
                Numerals.count(
                  day.day,
                  isArabic: AppStrings.of(context).isArabic,
                ),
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
                        : colors.accent,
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
