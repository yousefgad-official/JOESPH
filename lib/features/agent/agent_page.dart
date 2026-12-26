import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/screens_strings.dart';
import '../../data/db/app_database.dart';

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

/// Turns one permission on or off, and records that it happened.
Future<void> setAgentPermission(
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
