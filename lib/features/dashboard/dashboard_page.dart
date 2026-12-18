import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/sections.dart';
import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../design/app_amount.dart';
import '../../design/app_button.dart';
import '../../design/app_card.dart';
import '../../design/app_chip.dart';
import '../../design/app_list_tile.dart';
import '../../design/app_progress.dart';
import '../../design/app_scaffold.dart';
import '../../design/app_states.dart';
import '../../design/app_stat.dart';
import '../../domain/models/budget.dart';
import '../../domain/models/calendar_event.dart';
import '../../domain/models/task_item.dart';
import '../calendar/event_editor_page.dart';
import '../common/brand_mark.dart';
import '../tasks/task_editor_page.dart';

/// The home screen.
///
/// One question at the top: how is today going. Then the three things a person
/// actually opens this app for: what is due, what is on the calendar, and where
/// the money stands. Everything on it is a live read from the local database.
class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key, required this.onNavigate});

  final ValueChanged<AppSection> onNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings;
    final ar = s.isArabic;
    final now = ref.watch(todayProvider);
    final currency = ref.watch(currencyProvider);

    final tasks = ref.watch(boardTasksProvider).value ?? const <TaskItem>[];
    final events =
        ref.watch(todayEventsProvider).value ?? const <CalendarEvent>[];
    final totals = ref.watch(monthTotalsProvider);
    final balanceMinor = ref.watch(totalBalanceProvider);
    final budget = ref.watch(overallBudgetProvider);
    final habits = ref.watch(habitSummariesProvider);

    final openToday = tasks
        .where(
          (t) =>
              !t.isDone &&
              (t.isDueOn(now) || t.isOverdue(now) || t.dueAt == null),
        )
        .toList();
    final doneToday = tasks.where((t) {
      if (!t.isDone || t.completedAt == null) return false;
      final done = t.completedAt!;
      return done.year == now.year &&
          done.month == now.month &&
          done.day == now.day;
    }).toList();

    final planned = openToday.length + doneToday.length;
    final progress = planned == 0 ? 0.0 : doneToday.length / planned;
    final habitsDone = habits.where((h) => h.doneToday).length;
    final streak = habits.isEmpty
        ? 0
        : habits.map((h) => h.streak).reduce((a, b) => a > b ? a : b);

    final c = context.colors;

    return AppPage(
      header: _Header(now: now, onNavigate: onNavigate),
      children: [
        _ProgressCard(
          progress: progress,
          done: doneToday.length,
          planned: planned,
          events: events.length,
          habitsDone: habitsDone,
          habitsTotal: habits.length,
          streak: streak,
        ),
        const SizedBox(height: Space.m),
        Row(
          children: [
            Expanded(
              child: AppStatTile(
                label: s.t(S.dashBalance),
                value: Numerals.of(
                  Money(balanceMinor, currency)
                      .format(languageCode: s.locale.languageCode),
                  isArabic: ar,
                ),
                // The balance is opening balances plus what moved since, so the
                // card says so instead of showing a figure the month's income
                // and spending cannot explain.
                caption: s.t(S.dashBalanceOpening),
                icon: Icons.account_balance_wallet_outlined,
                tone: c.brand,
                onTap: () => onNavigate(AppSection.finance),
              ),
            ),
            const SizedBox(width: Space.m),
            Expanded(
              child: AppStatTile(
                label: s.t(S.dashSpent),
                value: Numerals.of(
                  Money(totals.expenseMinor, currency)
                      .format(languageCode: s.locale.languageCode),
                  isArabic: ar,
                ),
                icon: Icons.south_west_rounded,
                tone: c.accent,
                caption: Dates.monthShort(now, s.locale.languageCode),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.xxl),
        AppSectionHeader(
          title: s.t(S.dashTodayTasks),
          actionLabel: s.t(S.dashSeeAll),
          onAction: () => onNavigate(AppSection.notes),
        ),
        const SizedBox(height: Space.m),
        _TaskBlock(
          tasks: openToday.take(3).toList(),
          onNavigate: onNavigate,
        ),
        const SizedBox(height: Space.xxl),
        AppSectionHeader(
          title: s.t(S.dashTodayEvents),
          actionLabel: s.t(S.dashSeeAll),
          onAction: () => onNavigate(AppSection.calendar),
        ),
        const SizedBox(height: Space.m),
        _EventBlock(events: events.take(3).toList(), onNavigate: onNavigate),
        const SizedBox(height: Space.xxl),
        _BudgetBlock(budget: budget, currency: currency),
        const SizedBox(height: Space.xxl),
        _AssistantCard(onNavigate: onNavigate),
      ],
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.now, required this.onNavigate});

  final DateTime now;
  final ValueChanged<AppSection> onNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final hour = now.hour;
    final greeting = hour < 12
        ? s.t(S.greetingMorning)
        : hour < 17
        ? s.t(S.greetingAfternoon)
        : s.t(S.greetingEvening);
    final date = Numerals.of(
      Dates.fullDate(now, s.locale.languageCode),
      isArabic: s.isArabic,
    );

    return Row(
      children: [
        BrandLogo(size: 44, radius: 13),
        const SizedBox(width: Space.m),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(greeting, style: text.headlineSmall),
              const SizedBox(height: 1),
              Text(
                date,
                style: text.bodySmall?.copyWith(color: c.textSecondary),
              ),
            ],
          ),
        ),
        AppIconButton(
          icon: Icons.auto_awesome_outlined,
          tone: AppIconButtonTone.surface,
          tooltip: s.t(S.dashAssistant),
          onPressed: () => onNavigate(AppSection.assistant),
        ),
        const SizedBox(width: Space.s),
        AppIconButton(
          icon: Icons.tune_rounded,
          tone: AppIconButtonTone.surface,
          tooltip: s.t(L.settings),
          onPressed: () => onNavigate(AppSection.settings),
        ),
      ],
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.progress,
    required this.done,
    required this.planned,
    required this.events,
    required this.habitsDone,
    required this.habitsTotal,
    required this.streak,
  });

  final double progress;
  final int done;
  final int planned;
  final int events;
  final int habitsDone;
  final int habitsTotal;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final ar = s.isArabic;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final percent = '${(progress * 100).round()}%';

    return AppCard(
      padding: const EdgeInsets.all(Space.l),
      child: Column(
        children: [
          Row(
            children: [
              AppProgressRing(
                value: progress,
                size: 92,
                stroke: 9,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      Numerals.of(percent, isArabic: ar),
                      style: text.titleMedium?.copyWith(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.l),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.t(S.dashProgress), style: text.titleMedium),
                    const SizedBox(height: Space.s),
                    // One paragraph, so "٢ من ٥" can never break across lines:
                    // the count is the big figure and the rest rides its
                    // baseline.
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: Numerals.count(done, isArabic: ar),
                            style: text.displaySmall?.copyWith(
                              fontSize: 30,
                              height: 1.05,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          TextSpan(
                            text: ' ${s.t(S.dashOf)} '
                                '${Numerals.count(planned, isArabic: ar)}',
                            style: text.bodyLarge?.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.t(S.dashTodayTasks),
                      style: text.bodySmall?.copyWith(color: c.textTertiary),
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.l),
          Container(height: 1, color: c.divider),
          const SizedBox(height: Space.m),
          Row(
            children: [
              _MiniStat(
                icon: Icons.check_circle_outline_rounded,
                value: '${Numerals.count(done, isArabic: ar)}/'
                    '${Numerals.count(planned, isArabic: ar)}',
                label: s.t(S.dashTasksDone),
                tone: c.brand,
              ),
              _MiniStat(
                icon: Icons.event_available_outlined,
                value: Numerals.count(events, isArabic: ar),
                label: s.t(S.dashEvents),
                tone: c.textSecondary,
              ),
              _MiniStat(
                icon: Icons.local_fire_department_outlined,
                value: habitsTotal == 0
                    ? '—'
                    : '${Numerals.count(habitsDone, isArabic: ar)}/'
                          '${Numerals.count(habitsTotal, isArabic: ar)}',
                label: s.t(S.dashHabits),
                tone: c.accent,
              ),
              _MiniStat(
                icon: Icons.bolt_rounded,
                value: Numerals.count(streak, isArabic: ar),
                label: s.t(S.dashStreak),
                tone: c.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.tone,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: tone),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.titleSmall?.copyWith(fontSize: 14),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelSmall?.copyWith(
              color: c.textTertiary,
              fontSize: 10,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskBlock extends ConsumerWidget {
  const _TaskBlock({required this.tasks, required this.onNavigate});

  final List<TaskItem> tasks;
  final ValueChanged<AppSection> onNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings;
    final c = context.colors;

    if (tasks.isEmpty) {
      return AppCard(
        child: AppEmptyState(
          icon: Icons.task_alt_rounded,
          title: s.t(S.dashNoTasks),
          message: s.t(S.dashNoTasksBody),
          compact: true,
          actionLabel: s.t(S.tasksNew),
          onAction: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const TaskEditorPage()),
          ),
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: Column(
        children: [
          for (var i = 0; i < tasks.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.l),
                child: Divider(color: c.divider, height: 1),
              ),
            _TaskRow(task: tasks[i]),
          ],
        ],
      ),
    );
  }
}

class _TaskRow extends ConsumerWidget {
  const _TaskRow({required this.task});

  final TaskItem task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings;
    final ar = s.isArabic;
    final now = ref.watch(todayProvider);
    final overdue = task.isOverdue(now);

    return AppListTile(
      leading: AppCheckCircle(
        checked: task.isDone,
        semanticLabel: task.title,
        onChanged: (value) => ref
            .read(taskRepositoryProvider)
            .setStatus(task.id, value ? TaskStatus.done : TaskStatus.open),
      ),
      title: task.title,
      subtitle: task.dueAt == null
          ? null
          : Numerals.of(
              overdue
                  ? s.t(S.tasksOverdue)
                  : task.isDueOn(now)
                  ? s.t(S.tasksDueToday)
                  : Dates.dayMonth(task.dueAt!, s.locale.languageCode),
              isArabic: ar,
            ),
      trailing: task.priority == TaskPriority.high
          ? AppBadge(
              label: s.t(S.tasksPriorityHigh),
              tone: AppChipTone.accent,
              dot: true,
            )
          : null,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => TaskEditorPage(task: task)),
      ),
    );
  }
}

class _EventBlock extends StatelessWidget {
  const _EventBlock({required this.events, required this.onNavigate});

  final List<CalendarEvent> events;
  final ValueChanged<AppSection> onNavigate;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final c = context.colors;
    final text = Theme.of(context).textTheme;

    if (events.isEmpty) {
      return AppCard(
        child: AppEmptyState(
          icon: Icons.event_note_outlined,
          title: s.t(S.dashNoEvents),
          message: s.t(S.dashNoEventsBody),
          compact: true,
          actionLabel: s.t(S.calNewEvent),
          onAction: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const EventEditorPage()),
          ),
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: Column(
        children: [
          for (var i = 0; i < events.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.l),
                child: Divider(color: c.divider, height: 1),
              ),
            AppListTile(
              leading: SizedBox(
                width: 46,
                child: Text(
                  events[i].allDay
                      ? s.t(S.calAllDay)
                      : Numerals.of(
                          Dates.time(events[i].startsAt, 'en').substring(0, 5),
                          isArabic: s.isArabic,
                        ),
                  style: text.labelSmall?.copyWith(
                    color: c.textSecondary,
                    letterSpacing: 0,
                  ),
                ),
              ),
              title: events[i].title,
              subtitle: events[i].location,
              trailing: Container(
                width: 4,
                height: 26,
                decoration: BoxDecoration(
                  color: i == 0 ? c.brand : c.accent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              onTap: () => onNavigate(AppSection.calendar),
            ),
          ],
        ],
      ),
    );
  }
}

class _BudgetBlock extends ConsumerWidget {
  const _BudgetBlock({required this.budget, required this.currency});

  final BudgetProgress? budget;
  final String currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings;
    final ar = s.isArabic;
    final c = context.colors;
    final text = Theme.of(context).textTheme;

    if (budget == null) {
      return AppCard(
        child: AppEmptyState(
          icon: Icons.savings_outlined,
          title: s.t(S.finNoBudget),
          message: s.t(S.finNoBudgetBody),
          compact: true,
        ),
      );
    }

    final ratio = budget!.ratio;
    final left = budget!.limitMinor - budget!.spentMinor;
    final over = left < 0;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppIconBadge(icon: Icons.savings_outlined),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.t(S.dashBudget), style: text.titleSmall),
                    Text(
                      s.t(S.finBudgetTitle),
                      style: text.bodySmall?.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              AppAmount(
                minor: left.abs(),
                currency: currency,
                arabic: ar,
                style: text.titleSmall,
                color: over ? c.danger : c.textPrimary,
              ),
            ],
          ),
          const SizedBox(height: Space.l),
          AppProgressBar(
            value: ratio,
            tone: over
                ? AppProgressTone.danger
                : ratio > 0.85
                ? AppProgressTone.warning
                : AppProgressTone.brand,
            height: 10,
          ),
          const SizedBox(height: Space.s),
          Row(
            children: [
              Text(
                '${s.t(over ? S.finOver : S.finLeft)} '
                '${Numerals.of('${(ratio * 100).round()}%', isArabic: ar)}',
                style: text.labelSmall?.copyWith(
                  color: over ? c.danger : c.textSecondary,
                  letterSpacing: 0,
                ),
              ),
              const Spacer(),
              Text(
                Numerals.of(
                  '${Money(budget!.spentMinor, currency).format()} / '
                  '${Money(budget!.limitMinor, currency).format()}',
                  isArabic: ar,
                ),
                style: text.labelSmall?.copyWith(
                  color: c.textTertiary,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AssistantCard extends StatelessWidget {
  const _AssistantCard({required this.onNavigate});

  final ValueChanged<AppSection> onNavigate;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return AppCard(
      tone: AppCardTone.surface,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.brandSoft,
              borderRadius: BorderRadius.circular(Radii.md),
            ),
            child: Icon(Icons.auto_awesome_rounded, color: c.brand, size: 22),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t(S.dashAssistant), style: text.titleSmall),
                const SizedBox(height: 2),
                Text(
                  s.t(S.dashAssistantBody),
                  style: text.bodySmall?.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.s),
          AppButton(
            label: s.t(S.dashAssistantAction),
            onPressed: () => onNavigate(AppSection.assistant),
            variant: AppButtonVariant.secondary,
            size: AppButtonSize.sm,
          ),
        ],
      ),
    );
  }
}
