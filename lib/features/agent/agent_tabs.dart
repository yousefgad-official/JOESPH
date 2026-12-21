import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/format/dates.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../design/app_card.dart';
import '../../design/app_list_tile.dart';
import '../../design/app_states.dart';
import 'agent_page.dart';

/// The assistant's permissions, as a tab inside the assistant.
///
/// They used to live on a separate screen called "الوكيل", which put the same
/// switches in two places. The screen is gone: this is the one place the user
/// meets them, and the settings shortcut opens this tab.
class AgentPermissionsTab extends ConsumerWidget {
  const AgentPermissionsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final permissions =
        ref.watch(agentPermissionsProvider).value ??
        const <AgentPermission, bool>{};

    return ListView(
      padding: const EdgeInsets.only(top: Space.m, bottom: Space.l),
      children: [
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
                        setAgentPermission(context, ref, permission, value),
                    // No thumb colour here: it was set to `c.brand`, the same
                    // colour the selected track is painted, so an on switch was
                    // one flat blue capsule. The theme already picks a thumb
                    // that reads against the track in both states.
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
      ],
    );
  }
}

/// What the assistant did, newest first, as the second tab.
class AgentActivityTab extends ConsumerWidget {
  const AgentActivityTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings;
    final c = context.colors;
    final activity = ref.watch(auditEntriesProvider).value ?? const [];

    return ListView(
      padding: const EdgeInsets.only(top: Space.m, bottom: Space.l),
      children: [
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
                    for (final entry in activity.take(20))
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
}
