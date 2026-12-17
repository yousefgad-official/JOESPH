import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/sections.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../dashboard/dashboard_page.dart';
import '../finance/budget_alert_watcher.dart';
import '../finance/finance_page.dart';
import '../calendar/calendar_page.dart';
import '../assistant/assistant_page.dart';
import '../documents/documents_page.dart';
import '../qr/qr_page.dart';
import '../media/media_page.dart';
import '../worship/worship_page.dart';
import '../notes/notes_tasks_section.dart';
import '../settings/settings_page.dart';
import 'more_sheet.dart';
import '../health/medication_page.dart';

/// One design system, two shells: a thumb-driven bottom bar on Android and a
/// collapsible sidebar with keyboard shortcuts on Windows.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _railExtended = true;

  void _select(AppSection section) {
    ref.read(appSectionProvider.notifier).set(section);
  }

  Widget _pageFor(AppSection section) {
    return switch (section) {
      AppSection.home => DashboardPage(onNavigate: _select),
      AppSection.finance => const FinancePage(),
      AppSection.notes => const NotesTasksSection(),
      AppSection.calendar => const CalendarPage(),
      AppSection.adhkar => const WorshipPage(),
      AppSection.media => const MediaPage(),
      AppSection.documents => const DocumentsPage(),
      AppSection.qr => const QrPage(),
      AppSection.assistant => const AssistantPage(),
      AppSection.health => const MedicationPage(),
      AppSection.settings => const SettingsPage(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final section = ref.watch(appSectionProvider);
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= Breakpoints.rail;
        final page = KeyedSubtree(
          key: ValueKey(section),
          child: _pageFor(section),
        );
        final shell = isDesktop
            ? _DesktopShell(
                section: section,
                extended: _railExtended,
                onToggleRail: () =>
                    setState(() => _railExtended = !_railExtended),
                onSelect: _select,
                child: page,
              )
            : _MobileShell(section: section, onSelect: _select, child: page);
        return BudgetAlertWatcher(child: shell);
      },
    );
  }
}

class _MobileShell extends StatelessWidget {
  const _MobileShell({
    required this.section,
    required this.onSelect,
    required this.child,
  });

  final AppSection section;
  final ValueChanged<AppSection> onSelect;
  final Widget child;

  static const _primary = <AppSection>[
    AppSection.home,
    AppSection.finance,
    AppSection.notes,
    AppSection.calendar,
  ];

  /// The bottom bar uses short labels; the sidebar and the screen titles keep
  /// the full names.
  static const _shortLabels = <AppSection, String>{
    AppSection.home: L.navHome,
    AppSection.finance: L.navFinance,
    AppSection.notes: L.navTasks,
    AppSection.calendar: L.navCalendar,
  };

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final index = _primary.indexOf(section);
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index < 0 ? 0 : index,
        onDestinationSelected: (value) {
          if (value < _primary.length) {
            onSelect(_primary[value]);
          } else {
            showMoreSheet(context, onSelect);
          }
        },
        destinations: [
          for (final item in _primary)
            NavigationDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(item.selectedIcon),
              label: strings.t(_shortLabels[item] ?? item.labelKey),
              tooltip: strings.t(item.labelKey),
            ),
          NavigationDestination(
            icon: const Icon(Icons.grid_view_outlined),
            selectedIcon: const Icon(Icons.grid_view),
            label: strings.t('more'),
            tooltip: strings.t('more'),
          ),
        ],
      ),
    );
  }
}

class _DesktopShell extends StatelessWidget {
  const _DesktopShell({
    required this.section,
    required this.extended,
    required this.onToggleRail,
    required this.onSelect,
    required this.child,
  });

  final AppSection section;
  final bool extended;
  final VoidCallback onToggleRail;
  final ValueChanged<AppSection> onSelect;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);

    final destinations = [
      for (final item in AppSection.values)
        NavigationRailDestination(
          icon: Icon(item.icon),
          selectedIcon: Icon(item.selectedIcon),
          label: Text(strings.t(item.labelKey)),
          padding: const EdgeInsets.symmetric(vertical: 2),
        ),
    ];

    // Ctrl+1 ... Ctrl+0 jump straight to a section, in sidebar order.
    const digitKeys = [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
      LogicalKeyboardKey.digit5,
      LogicalKeyboardKey.digit6,
      LogicalKeyboardKey.digit7,
      LogicalKeyboardKey.digit8,
      LogicalKeyboardKey.digit9,
      LogicalKeyboardKey.digit0,
    ];
    final bindings = <ShortcutActivator, VoidCallback>{
      // Only as many shortcuts as there are digit keys; a section added later
      // must not index past the end of the list.
      for (var i = 0;
          i < AppSection.values.length && i < digitKeys.length;
          i++)
        SingleActivator(digitKeys[i], control: true): () =>
            onSelect(AppSection.values[i]),
    };

    return CallbackShortcuts(
      bindings: bindings,
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: Row(
            children: [
              NavigationRail(
                extended: extended,
                minExtendedWidth: 232,
                selectedIndex: AppSection.values.indexOf(section),
                onDestinationSelected: (index) =>
                    onSelect(AppSection.values[index]),
                labelType: extended
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.selected,
                groupAlignment: -0.85,
                leading: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: Space.m,
                    horizontal: Space.s,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: extended ? '<<' : '>>',
                        onPressed: onToggleRail,
                        icon: Icon(
                          extended
                              ? Icons.keyboard_double_arrow_right
                              : Icons.keyboard_double_arrow_left,
                        ),
                      ),
                      if (extended) ...[
                        const SizedBox(width: Space.s),
                        Text(
                          'JOESPH',
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.secondary,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                trailing: Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: Space.l),
                      child: Icon(
                        Icons.lock_outline,
                        size: 16,
                        color: theme.colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                  ),
                ),
                destinations: destinations,
              ),
              const VerticalDivider(width: 1),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}
