import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/storage_migration.dart';
import '../../app/sections.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/notifications/quick_add_shortcut.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../design/app_card.dart';
import '../../design/section_back.dart';
import '../../design/app_dialog.dart';
import '../../design/app_nav.dart';
import '../assistant/assistant_page.dart';
import '../search/search_page.dart';
import '../calendar/calendar_page.dart';
import '../calendar/event_editor_page.dart';
import '../common/notification_permission_notice.dart';
import '../dashboard/dashboard_page.dart';
import '../documents/documents_section.dart';
import '../finance/budget_alert_watcher.dart';
import '../finance/finance_page.dart';
import '../finance/transaction_editor_page.dart';
import '../health/medication_page.dart';
import '../media/media_page.dart';
import '../notes/note_editor_page.dart';
import '../notes/notes_tasks_section.dart';
import '../qr/qr_page.dart';
import '../settings/settings_page.dart';
import '../tasks/task_editor_page.dart';
import '../tasks/tasks_page.dart';
import '../worship/worship_page.dart';
import '../../domain/models/txn.dart';
import 'more_sheet.dart';

/// One design system, two shells: a thumb-driven bottom bar on Android and a
/// collapsible sidebar with keyboard shortcuts on Windows.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _railExtended = true;

  @override
  void initState() {
    super.initState();
    // Files the picker left in the cache are moved into the app's storage once,
    // quietly, after the first frame. A failure here never stops the app.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      StorageMigration(ref.read(databaseProvider)).runOnce();
      unawaited(_maybeRequestNotificationsOnce());
    });
    // A press on the quick-add shortcut in the notification shade opens a blank
    // note. It is handled here rather than in the app widget because the shell
    // sits inside the lock gate: a press while the app is locked waits for the
    // PIN instead of drawing an editor over the lock screen.
    QuickAddShortcut.requests.addListener(_onQuickAddRequest);
  }

  int _answeredQuickAdds = 0;

  void _onQuickAddRequest() {
    final requests = QuickAddShortcut.requests.value;
    if (requests == _answeredQuickAdds) return;
    _answeredQuickAdds = requests;
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const NoteEditorPage()),
    );
  }

  @override
  void dispose() {
    QuickAddShortcut.requests.removeListener(_onQuickAddRequest);
    super.dispose();
  }

  Future<void> _maybeRequestNotificationsOnce() async {
    if (!Platform.isAndroid) return;
    final repository = ref.read(settingsRepositoryProvider);
    try {
      final settings = await repository.read();
      if (settings.notificationPermissionPrompted) return;

      await NotificationService.initialize().timeout(
        const Duration(seconds: 20),
      );
      final permissions = await NotificationService.check();
      if (permissions.notificationsGranted) {
        await repository.write(
          settings.copyWith(notificationPermissionPrompted: true),
        );
        return;
      }
      if (!mounted) return;

      final strings = context.strings;
      final enable = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.notifications_active_outlined),
          title: Text(strings.t(S.notificationPermissionTitle)),
          content: Text(strings.t(S.notificationPermissionBody)),
          actions: [
            TextButton.icon(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              icon: const Icon(Icons.schedule_outlined),
              label: Text(strings.t(S.notificationPermissionLater)),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              icon: const Icon(Icons.notifications_active_outlined),
              label: Text(strings.t(S.notificationPermissionEnable)),
            ),
          ],
        ),
      );
      if (!mounted) return;
      await repository.write(
        settings.copyWith(notificationPermissionPrompted: true),
      );
      if (enable == true) {
        await NotificationService.requestNotificationsOnly();
      }
    } catch (error) {
      debugPrint('JOESPH notification permission prompt failed: $error');
    }
  }

  void _select(AppSection section) {
    ref.read(appSectionProvider.notifier).set(section);
  }

  void _openMore() {
    showMoreSheet(context, (section) => _select(section));
  }

  void _openCreate() {
    showAppSheet<void>(
      context,
      title: context.strings.t(S.addSheetTitle),
      subtitle: context.strings.t(S.addSheetSubtitle),
      child: _CreateGrid(
        onPick: (builder) {
          Navigator.of(context).pop();
          Navigator.of(context).push(MaterialPageRoute<void>(builder: builder));
        },
      ),
    );
  }

  Widget _pageFor(AppSection section) {
    return switch (section) {
      AppSection.home => DashboardPage(onNavigate: _select),
      AppSection.tasks => TasksPage(onOpenMore: _openMore),
      AppSection.finance => FinancePage(onOpenMore: _openMore),
      AppSection.notes => const NotesTasksSection(),
      AppSection.calendar => CalendarPage(onOpenMore: _openMore),
      AppSection.adhkar => const WorshipPage(),
      AppSection.media => const MediaPage(),
      AppSection.documents => const DocumentsSection(),
      AppSection.qr => const QrPage(),
      AppSection.assistant => AssistantPage(onOpenMore: _openMore),
      AppSection.search => SearchPage(onOpen: _select),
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
        // The tabs are places the user already is; every other section is
        // reached from Home or the tools sheet, so it gets a way back.
        const tabs = <AppSection>[
          AppSection.home,
          AppSection.adhkar,
          AppSection.assistant,
        ];
        final withBack = tabs.contains(section)
            ? page
            : SectionBack(onBack: () => _select(AppSection.home), child: page);
        final shell = isDesktop
            ? _DesktopShell(
                section: section,
                extended: _railExtended,
                onToggleRail: () =>
                    setState(() => _railExtended = !_railExtended),
                onSelect: _select,
                onCreate: _openCreate,
                child: withBack,
              )
            : _MobileShell(
                section: section,
                onSelect: _select,
                onCreate: _openCreate,
                onOpenTools: _openMore,
                child: withBack,
              );
        return NotificationPermissionNotice(
          banner: true,
          child: BudgetAlertWatcher(child: shell),
        );
      },
    );
  }
}

class _MobileShell extends StatelessWidget {
  const _MobileShell({
    required this.section,
    required this.onSelect,
    required this.onCreate,
    required this.onOpenTools,
    required this.child,
  });

  final AppSection section;
  final ValueChanged<AppSection> onSelect;
  final VoidCallback onCreate;
  final VoidCallback onOpenTools;
  final Widget child;

  /// The bar's tabs, in its order. The last item opens the tools sheet instead
  /// of a section, so it is not in this list.
  static const _destinations = <AppSection>[
    AppSection.home,
    AppSection.adhkar,
    AppSection.assistant,
  ];

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final index = _destinations.indexOf(section);
    return Scaffold(
      body: child,
      bottomNavigationBar: AppBottomBar(
        items: [
          AppNavItem(
            label: s.t(L.navHome),
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
          ),
          AppNavItem(
            label: s.t(L.adhkar),
            icon: Icons.mosque_outlined,
            selectedIcon: Icons.mosque,
          ),
          AppNavItem(
            label: s.t(L.navAssistant),
            icon: Icons.smart_toy_outlined,
            selectedIcon: Icons.smart_toy,
          ),
          AppNavItem(
            label: s.t(S.navTools),
            icon: Icons.grid_view_outlined,
            selectedIcon: Icons.grid_view_rounded,
          ),
        ],
        // A section that is not one of the four tabs (QR, notes, documents,
        // health, adhkar) lights no tab. Falling back to 0 lit Home on a
        // screen the user did not reach from Home.
        index: index,
        onSelect: (i) => i < _destinations.length
            ? onSelect(_destinations[i])
            : onOpenTools(),
        // The bar draws its add button only when it is given one. The shell
        // handed the callback to this widget and never passed it on, so on a
        // phone there was no way to open the add sheet at all.
        onCreate: onCreate,
        createLabel: s.t(S.addSheetTitle),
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
    required this.onCreate,
    required this.child,
  });

  final AppSection section;
  final bool extended;
  final VoidCallback onToggleRail;
  final ValueChanged<AppSection> onSelect;
  final VoidCallback onCreate;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final c = context.colors;
    final items = <AppNavItem>[
      for (final item in AppSection.values)
        AppNavItem(
          label: s.t(item.labelKey),
          icon: item.icon,
          selectedIcon: item.selectedIcon,
        ),
    ];
    // A Scaffold, like the phone shell has: without one there is no Material
    // ancestor at all, and every TextField on a wide screen throws "No
    // Material widget found". The route's own constraints are what a Scaffold
    // would normally supply.
    return Scaffold(
      body: Row(
        children: [
          AppSidebar(
            items: items,
            index: AppSection.values.indexOf(section),
            onSelect: (i) => onSelect(AppSection.values[i]),
            extended: extended,
            onToggle: onToggleRail,
            pinnedIndex: AppSection.values.indexOf(AppSection.settings),
            header: extended
                ? Text(
                    'JOESPH',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(letterSpacing: 1.2),
                  )
                : const Icon(Icons.check_rounded),
            footer: AppNavItemButton(
              label: s.t(S.addSheetTitle),
              onTap: onCreate,
            ),
          ),
          Expanded(
            child: Container(color: c.bg, child: child),
          ),
        ],
      ),
    );
  }
}

/// The one button that adds anything: a small sheet with the five things the
/// app can create. Every row opens the real editor for that thing.
class _CreateGrid extends StatelessWidget {
  const _CreateGrid({required this.onPick});

  final void Function(Widget Function(BuildContext)) onPick;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final c = context.colors;
    final text = Theme.of(context).textTheme;

    final options = <(IconData, String, Widget Function(BuildContext))>[
      (
        Icons.check_circle_outline_rounded,
        s.t(S.addTask),
        (_) => const TaskEditorPage(),
      ),
      (
        Icons.north_east_rounded,
        s.t(S.addExpense),
        (_) => const TransactionEditorPage(initialType: TxnType.expense),
      ),
      (
        Icons.south_west_rounded,
        s.t(S.addIncome),
        (_) => const TransactionEditorPage(initialType: TxnType.income),
      ),
      (Icons.event_outlined, s.t(S.addEvent), (_) => const EventEditorPage()),
      (Icons.edit_note_rounded, s.t(S.addNote), (_) => const NoteEditorPage()),
    ];

    return GridView.count(
      shrinkWrap: true,
      crossAxisCount: 3,
      mainAxisSpacing: Space.m,
      crossAxisSpacing: Space.m,
      // A tile slightly taller than it is wide. At 1.05 the icon, the gap and a
      // two-line label were 1.5 points too tall; at 1.0 they were still 2.3 too
      // tall on a 393-wide phone, where three columns leave 83.7 points a tile
      // and the label wraps. 0.92 gives the two lines the room they need.
      childAspectRatio: 0.92,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (final option in options)
          GestureDetector(
            onTap: () => onPick(option.$3),
            child: AppCard(
              padding: const EdgeInsets.all(Space.m),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c.brandSoft,
                      borderRadius: BorderRadius.circular(Radii.sm),
                    ),
                    child: Icon(option.$1, color: c.brand, size: 20),
                  ),
                  const SizedBox(height: Space.s),
                  Text(
                    option.$2,
                    textAlign: TextAlign.center,
                    // A longer label wraps to two lines and stops there: the
                    // third line would fall outside the tile.
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelMedium,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// The sidebar's primary action.
class AppNavItemButton extends StatelessWidget {
  const AppNavItemButton({super.key, required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: c.brand, borderRadius: Radii.mdBorder),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_rounded, color: c.onBrand, size: 20),
            const SizedBox(width: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: c.onBrand),
            ),
          ],
        ),
      ),
    );
  }
}
