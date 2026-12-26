import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/sections.dart';
import '../../core/format/dates.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../design/app_card.dart';
import '../../design/app_list_tile.dart';
import '../../design/app_scaffold.dart';
import '../../design/app_states.dart';
import '../../design/app_text_field.dart';

/// One search hit: what it is, what it says, and where it lives.
class SearchHit {
  const SearchHit({
    required this.section,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final AppSection section;
  final String title;
  final String subtitle;
  final IconData icon;
}

/// One group of hits, so the results read as "tasks, then notes" instead of one
/// long undifferentiated list.
class SearchGroup {
  const SearchGroup({
    required this.section,
    required this.title,
    required this.hits,
  });

  final AppSection section;
  final String title;
  final List<SearchHit> hits;
}

/// Search across what the app actually stores. Anything the app has no index
/// for is named at the bottom as unavailable, rather than shown as an empty
/// result that looks like a real "nothing found".
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key, this.onOpen});

  final void Function(AppSection section)? onOpen;

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final ar = s.isArabic;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final locale = s.locale.languageCode;

    final groups = _search(ref, s, locale);
    final total = groups.fold<int>(0, (sum, group) => sum + group.hits.length);

    return AppPage(
      header: AppPageHeader(
        title: s.t(S.searchTitle),
        subtitle: s.t(S.searchSubtitle),
      ),
      children: [
        AppTextField(
          controller: _controller,
          label: s.t(S.searchFieldLabel),
          hint: s.t(S.searchHint),
          prefixIcon: Icons.search_rounded,
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: Space.l),
        if (_query.trim().isEmpty)
          AppCard(
            child: AppEmptyState(
              icon: Icons.search_rounded,
              title: s.t(S.searchStart),
              message: s.t(S.searchStartBody),
              compact: true,
            ),
          )
        else ...[
          Text(
            Numerals.of(
              s.t(S.searchResults).replaceFirst('{}', '$total'),
              isArabic: ar,
            ),
            style: text.bodySmall?.copyWith(color: c.textTertiary),
          ),
          const SizedBox(height: Space.m),
          for (final group in groups)
            if (group.hits.isNotEmpty) ...[
              AppSectionHeader(
                // Brackets, not a middle dot: at this size the dot sat next
                // to the digit and read as a zero, so one result looked like
                // ten.
                title:
                    '${group.title} ('
                    '${Numerals.count(group.hits.length, isArabic: ar)})',
                actionLabel: s.t(S.searchOpen),
                onAction: widget.onOpen == null
                    ? null
                    : () => widget.onOpen!(group.section),
              ),
              const SizedBox(height: Space.s),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final hit in group.hits.take(3))
                      AppListTile(
                        title: hit.title,
                        subtitle: hit.subtitle,
                        icon: hit.icon,
                        iconColor: c.brand,
                        dense: true,
                        onTap: widget.onOpen == null
                            ? null
                            : () => widget.onOpen!(hit.section),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: Space.xl),
            ],
          if (total == 0)
            AppCard(
              child: AppEmptyState(
                icon: Icons.search_off_rounded,
                title: s.t(S.searchNothing),
                message: s.t(S.searchNothingBody),
                compact: true,
              ),
            ),
          const SizedBox(height: Space.l),
          Text(
            s.t(S.searchUnavailable),
            style: text.bodySmall?.copyWith(color: c.textTertiary),
          ),
        ],
      ],
    );
  }

  List<SearchGroup> _search(WidgetRef ref, AppStrings s, String locale) {
    final query = _query.trim().toLowerCase();
    bool has(String? value) =>
        value != null && value.toLowerCase().contains(query);

    final tasks = (ref.watch(boardTasksProvider).value ?? const [])
        .where((task) => has(task.title) || has(task.notes))
        .map(
          (task) => SearchHit(
            section: AppSection.tasks,
            title: task.title,
            subtitle: task.dueAt == null
                ? s.t(S.agentNoDue)
                : Dates.dayMonth(task.dueAt!, locale),
            icon: Icons.check_circle_outline_rounded,
          ),
        )
        .toList();

    final notes = (ref.watch(notesProvider).value ?? const [])
        .where((note) => has(note.title) || has(note.body))
        .map(
          (note) => SearchHit(
            section: AppSection.notes,
            title: note.title.isEmpty ? s.t(S.searchUntitled) : note.title,
            subtitle: Dates.dayMonth(note.updatedAt, locale),
            icon: Icons.edit_note_outlined,
          ),
        )
        .toList();

    final categories = ref.watch(categoriesByIdProvider);
    final money = (ref.watch(monthTransactionsProvider).value ?? const [])
        .where((txn) => has(txn.payee) || has(txn.note))
        .map(
          (txn) => SearchHit(
            section: AppSection.finance,
            title: txn.payee?.trim().isNotEmpty == true
                ? txn.payee!
                : (categories[txn.categoryId]?.name ?? s.t(S.searchUntitled)),
            subtitle: Dates.dayMonth(txn.occurredAt, locale),
            icon: Icons.receipt_long_outlined,
          ),
        )
        .toList();

    final chats = (ref.watch(assistantMessagesProvider).value ?? const [])
        .where((message) => has(message.content))
        .map(
          (message) => SearchHit(
            section: AppSection.assistant,
            title: message.content,
            subtitle: Dates.dayMonth(message.createdAt, locale),
            icon: Icons.chat_bubble_outline_rounded,
          ),
        )
        .toList();

    final documents = (ref.watch(documentsProvider).value ?? const [])
        .where((doc) => has(doc.title))
        .map(
          (doc) => SearchHit(
            section: AppSection.documents,
            title: doc.title,
            subtitle: Dates.dayMonth(doc.addedAt, locale),
            icon: Icons.description_outlined,
          ),
        )
        .toList();

    // A medicine the user added is a thing they look for by name, and the
    // search screen used to say it was not indexed at all.
    final medications = (ref.watch(medicationsProvider).value ?? const [])
        .where((med) => has(med.name) || has(med.notes))
        .map(
          (med) => SearchHit(
            section: AppSection.health,
            title: med.name,
            subtitle: med.dose?.trim().isNotEmpty == true
                ? med.dose!
                : s.t(S.searchMedication),
            icon: Icons.medication_outlined,
          ),
        )
        .toList();

    return [
      SearchGroup(
        section: AppSection.tasks,
        title: s.t(S.tasksTitle),
        hits: tasks,
      ),
      SearchGroup(
        section: AppSection.notes,
        title: s.t(S.searchNotes),
        hits: notes,
      ),
      SearchGroup(
        section: AppSection.finance,
        title: s.t(S.searchMoney),
        hits: money,
      ),
      SearchGroup(
        section: AppSection.assistant,
        title: s.t(S.searchChats),
        hits: chats,
      ),
      SearchGroup(
        section: AppSection.documents,
        title: s.t(S.searchDocuments),
        hits: documents,
      ),
      SearchGroup(
        section: AppSection.health,
        title: s.t(S.searchMedications),
        hits: medications,
      ),
    ];
  }
}
