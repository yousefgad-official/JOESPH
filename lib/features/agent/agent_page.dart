import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/format/dates.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../data/db/app_database.dart';
import '../../design/app_card.dart';
import '../../design/app_list_tile.dart';
import '../../design/app_scaffold.dart';
import '../../design/app_stat.dart';
import '../../design/app_states.dart';
import '../../domain/models/task_item.dart';

/// One thing the agent is allowed to do. Stored as a settings entry, so it
/// survives a restart and lives in the same database as the rest of the data.
enum AgentPermission {
  finance('agent_perm_finance', true),
  tasks('agent_perm_tasks', true),
  memory('agent_perm_memory', true),
  notify('agent_perm_notify', false);

  const AgentPermission(this.key, this.defaultOn);

  final String key;
  final bool defaultOn;

  String labelKey() => switch (this) {
    AgentPermission.finance => S.agentPermFinance,
    AgentPermission.tasks => S.agentPermTasks,
    AgentPermission.memory => S.agentPermMemory,
    AgentPermission.notify => S.agentPermNotify,
  };

  String noteKey() => switch (this) {
    AgentPermission.finance => S.agentPermFinanceNote,
    AgentPermission.tasks => S.agentPermTasksNote,
    AgentPermission.memory => S.agentPermMemoryNote,
    AgentPermission.notify => S.agentPermNotifyNote,
  };
}

/// What the agent may do, read from the settings table.
final agentPermissionsProvider = StreamProvider<Map<AgentPermission, bool>>((
  ref,
) {
  final db = ref.watch(databaseProvider);
  return db.select(db.settingsEntries).watch().map((rows) {
    final stored = {for (final row in rows) row.key: row.value};
    return {
      for (final permission in AgentPermission.values)
        permission: stored.containsKey(permission.key)
            ? stored[permission.key] == '1'
            : permission.defaultOn,
    };
  });
});

/// The agent's control surface: what it is working on, what it finished, what
/// it is allowed to do, and what it has done.
class AgentPage extends ConsumerWidget {
  const AgentPage({super.key, this.onOpenTasks});

  final VoidCallback? onOpenTasks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings;
    final ar = s.isArabic;
    final c = context.colors;
    final text = Theme.of(context).textTheme;

    final tasks = ref.watch(boardTasksProvider).value ?? const <TaskItem>[];
    final permissions =
        ref.watch(agentPermissionsProvider).value ??
        const <AgentPermission, bool>{};
    final activity = ref.watch(auditEntriesProvider).value ?? const [];

    final now = ref.watch(todayProvider);
    final today = Dates.startOfDay(now);
    final running = tasks
        .where((t) => t.status == TaskStatus.open)
        .toList(growable: false);
    final finishedToday = tasks
        .where(
          (t) =>
              t.status == TaskStatus.done &&
              t.completedAt != null &&
              Dates.startOfDay(t.completedAt!) == today,
        )
        .toList(growable: false);
    final granted = permissions.values.where((on) => on).length;

    return AppPage(
      header: AppPageHeader(
        title: s.t(S.agentTitle),
        subtitle: s.t(S.agentSubtitle),
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: AppStatTile(
                label: s.t(S.agentRunning),
                value: Numerals.count(running.length, isArabic: ar),
                icon: Icons.play_circle_outline_rounded,
                tone: c.brand,
              ),
            ),
            const SizedBox(width: Space.m),
            Expanded(
              child: AppStatTile(
                label: s.t(S.agentDoneToday),
                value: Numerals.count(finishedToday.length, isArabic: ar),
                icon: Icons.task_alt_rounded,
                tone: c.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.m),
        Row(
          children: [
            Expanded(
              child: AppStatTile(
                label: s.t(S.agentPermissions),
                value:
                    '${Numerals.count(granted, isArabic: ar)}/'
                    '${Numerals.count(AgentPermission.values.length, isArabic: ar)}',
                icon: Icons.shield_outlined,
                tone: c.accent,
              ),
            ),
            const SizedBox(width: Space.m),
            Expanded(
              child: AppStatTile(
                label: s.t(S.agentActivity),
                value: Numerals.count(activity.length, isArabic: ar),
                icon: Icons.history_rounded,
                tone: c.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.xxl),
        AppSectionHeader(
          title: s.t(S.agentRunning),
          actionLabel: onOpenTasks == null ? null : s.t(S.agentOpenTasks),
          onAction: onOpenTasks,
        ),
        const SizedBox(height: Space.m),
        AppCard(
          padding: EdgeInsets.zero,
          child: running.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(Space.l),
                  child: AppEmptyState(
                    icon: Icons.inbox_outlined,
                    title: s.t(S.agentNothingRunning),
                    message: s.t(S.agentNothingRunningBody),
                    compact: true,
                  ),
                )
              : Column(
                  children: [
                    for (final task in running.take(4))
                      AppListTile(
                        title: task.title,
                        subtitle: task.dueAt == null
                            ? s.t(S.agentNoDue)
                            : Numerals.of(
                                Dates.dayMonth(task.dueAt!, s.locale.languageCode),
                                isArabic: s.isArabic,
                              ),
                        icon: Icons.radio_button_unchecked_rounded,
                        iconColor: c.brand,
                        onTap: onOpenTasks,
                      ),
                  ],
                ),
        ),
        const SizedBox(height: Space.xxl),
        AppSectionHeader(title: s.t(S.agentPermissions)),
        const SizedBox(height: Space.m),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final permission in AgentPermission.values)
                AppListTile(
                  title: s.t(permission.labelKey()),
                  subtitle: s.t(permission.noteKey()),
                  trailing: Switch.adaptive(
                    value: permissions[permission] ?? permission.defaultOn,
                    onChanged: (value) =>
                        _setPermission(context, ref, permission, value),
                    activeThumbColor: c.brand,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: Space.s),
        Text(
          s.t(S.agentPermissionsNote),
          style: text.bodySmall?.copyWith(color: c.textTertiary),
        ),
        const SizedBox(height: Space.xxl),
        AppSectionHeader(title: s.t(S.agentActivity)),
        const SizedBox(height: Space.m),
        AppCard(
          padding: EdgeInsets.zero,
          child: activity.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(Space.l),
                  child: AppEmptyState(
                    icon: Icons.history_toggle_off_rounded,
                    title: s.t(S.agentActivityEmpty),
                    message: s.t(S.agentActivityEmptyBody),
                    compact: true,
                  ),
                )
              : Column(
                  children: [
                    for (final entry in activity.take(8))
                      AppListTile(
                        title: entry.detail,
                        subtitle:
                            '${Numerals.of(Dates.dayMonth(entry.at, s.locale.languageCode), isArabic: s.isArabic)}'
                            ' · ${Numerals.of(Dates.time(entry.at, s.locale.languageCode), isArabic: s.isArabic)}',
                        icon: Icons.bolt_rounded,
                        iconColor: c.textSecondary,
                        dense: true,
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Future<void> _setPermission(
    BuildContext context,
    WidgetRef ref,
    AgentPermission permission,
    bool value,
  ) async {
    final s = context.strings;
    final db = ref.read(databaseProvider);
    await db
        .into(db.settingsEntries)
        .insertOnConflictUpdate(
          SettingsEntriesCompanion.insert(
            key: permission.key,
            value: value ? '1' : '0',
          ),
        );
    await ref
        .read(auditRepositoryProvider)
        .record(
          'agent_permission',
          '${s.t(permission.labelKey())}: '
          '${s.t(value ? S.agentOn : S.agentOff)}',
        );
  }
}
