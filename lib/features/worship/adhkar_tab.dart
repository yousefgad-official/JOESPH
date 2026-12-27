import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/custom_dhikr.dart';
import '../../domain/models/adhkar.dart';
import '../../domain/repositories/worship_repository.dart';
import '../common/section_card.dart';
import '../common/toast.dart';
import 'adhkar_library.dart';

/// The adhkar of «حصن المسلم»: the chapters of the book, the daily ones first,
/// and one screen per chapter with a counter on every item.
class AdhkarTab extends ConsumerStatefulWidget {
  const AdhkarTab({super.key});

  @override
  ConsumerState<AdhkarTab> createState() => _AdhkarTabState();
}

class _AdhkarTabState extends ConsumerState<AdhkarTab> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final library = ref.watch(adhkarLibraryProvider);

    return library.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(Space.l),
          child: Text(
            '$error',
            textDirection: TextDirection.ltr,
            style: theme.textTheme.bodySmall,
          ),
        ),
      ),
      data: (chapters) {
        final query = _query.trim();
        final visible = query.isEmpty
            ? chapters
            : chapters
                  .where(
                    (chapter) =>
                        chapter.title.contains(query) ||
                        chapter.items.any((item) => item.text.contains(query)),
                  )
                  .toList();
        return ListView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + 112,
          ),
          children: [
            const _AttributionCard(),
            const SizedBox(height: Space.m),
            TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                isDense: true,
                hintText: strings.t(L.searchAdhkar),
                prefixIcon: const Icon(Icons.search, size: 20),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: Space.m,
                  vertical: Space.m,
                ),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: Space.m),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _addDhikr(context, ref),
                icon: const Icon(Icons.add, size: 18),
                label: Text(strings.t(L.addDhikr)),
              ),
            ),
            const SizedBox(height: Space.m),
            _MyAdhkar(onEdit: (dhikr) => _addDhikr(context, ref, dhikr)),
            const SizedBox(height: Space.m),
            _FavouritesTile(chapters: chapters),
            const SizedBox(height: Space.m),
            for (final chapter in visible) ...[
              if (chapter.id == AdhkarLibrary.morningEveningChapterId) ...[
                // The book gives the morning and the evening adhkar as one
                // chapter of twenty-four texts read twice a day. One list with
                // one set of counters meant the evening opened already done, so
                // each reading is its own session with its own numbers.
                _ChapterTile(
                  chapter: chapter,
                  title: strings.t(L.adhkarMorning),
                  session: 'am',
                  icon: Icons.wb_sunny_outlined,
                ),
                const SizedBox(height: Space.s),
                _ChapterTile(
                  chapter: chapter,
                  title: strings.t(L.adhkarEvening),
                  session: 'pm',
                  icon: Icons.nightlight_outlined,
                ),
              ] else
                _ChapterTile(chapter: chapter),
              const SizedBox(height: Space.s),
            ],
          ],
        );
      },
    );
  }
}

/// Asks for a dhikr of the user's own: its words, what they know about its
/// virtue or where they took it from, and how many times they want to say it.
extension on _AdhkarTabState {
  Future<void> _addDhikr(
    BuildContext context,
    WidgetRef ref, [
    CustomDhikr? existing,
  ]) async {
    final strings = context.strings;
    final body = TextEditingController(text: existing?.body ?? '');
    final source = TextEditingController(text: existing?.source ?? '');
    final target = TextEditingController(
      text: existing?.target?.toString() ?? '',
    );
    final saved = await showDialog<CustomDhikr>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.t(existing == null ? L.addDhikr : L.editDhikr)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: body,
                autofocus: true,
                maxLines: 3,
                minLines: 1,
                decoration: InputDecoration(
                  labelText: strings.t(L.dhikrText),
                  hintText: strings.t(L.dhikrTextHint),
                ),
              ),
              const SizedBox(height: Space.s),
              TextField(
                controller: source,
                decoration: InputDecoration(
                  labelText: strings.t(L.dhikrSource),
                  helperText: strings.t(L.dhikrSourceHint),
                ),
              ),
              const SizedBox(height: Space.s),
              TextField(
                controller: target,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: strings.t(L.dhikrTarget),
                  helperText: strings.t(L.dhikrTargetHint),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(strings.t('cancel')),
          ),
          FilledButton(
            onPressed: () {
              final text = body.text.trim();
              if (text.isEmpty) return;
              Navigator.of(dialogContext).pop(
                CustomDhikr(
                  id: existing?.id ?? const Uuid().v4(),
                  body: text,
                  source: source.text.trim().isEmpty
                      ? null
                      : source.text.trim(),
                  target: int.tryParse(target.text.trim()),
                  createdAt: existing?.createdAt ?? DateTime.now(),
                ),
              );
            },
            child: Text(strings.t('save')),
          ),
        ],
      ),
    );
    if (saved == null) return;
    await ref.read(worshipRepositoryProvider).saveCustomDhikr(saved);
  }
}

/// The adhkar the user wrote, in their own block: the shipped book is not
/// theirs to change, so theirs sit apart and are the only ones they can edit
/// or remove.
class _MyAdhkar extends ConsumerWidget {
  const _MyAdhkar({required this.onEdit});

  final void Function(CustomDhikr dhikr) onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final mine = ref.watch(customDhikrProvider).value ?? const <CustomDhikr>[];
    if (mine.isEmpty) return const SizedBox.shrink();
    return SectionCard(
      title: strings.t(L.myAdhkar),
      child: Column(
        children: [
          for (final dhikr in mine)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dhikr.body,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.6,
                          ),
                        ),
                        if ((dhikr.source ?? '').isNotEmpty)
                          Text(
                            dhikr.source!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (dhikr.target != null)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: Space.xs),
                      child: Text(
                        'x${dhikr.target}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.secondary,
                        ),
                      ),
                    ),
                  IconButton(
                    tooltip: strings.t('edit'),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => onEdit(dhikr),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                  ),
                  IconButton(
                    tooltip: strings.t('delete'),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => ref
                        .read(worshipRepositoryProvider)
                        .deleteCustomDhikr(dhikr.id),
                    icon: const Icon(Icons.delete_outline, size: 18),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Shows the source notice in full above the adhkar list.
class _AttributionCard extends StatelessWidget {
  const _AttributionCard();

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    return SectionCard(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.m,
        vertical: Space.s,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              Icons.menu_book_outlined,
              size: 16,
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(width: Space.s),
          Expanded(
            child: Text(
              strings.t(L.adhkarReviewNotice),
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                height: 1.5,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FavouritesTile extends ConsumerWidget {
  const _FavouritesTile({required this.chapters});

  final List<AdhkarChapter> chapters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final favourites =
        ref.watch(adhkarFavouritesProvider).value ?? const <String>{};
    final items = [
      for (final chapter in chapters)
        for (final item in chapter.items)
          if (favourites.contains(item.id)) item,
    ];
    return SectionCard(
      onTap: items.isEmpty
          ? null
          : () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AdhkarChapterPage(
                  title: strings.t(L.favouritesOnly),
                  items: items,
                ),
              ),
            ),
      child: Row(
        children: [
          Icon(
            Icons.star_outline,
            size: 20,
            color: theme.colorScheme.secondary,
          ),
          const SizedBox(width: Space.s),
          Expanded(
            child: Text(
              strings.t(L.favouritesOnly),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            Numerals.count(items.length, isArabic: strings.isArabic),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: Space.xs),
          Icon(
            Icons.chevron_right,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

class _ChapterTile extends StatelessWidget {
  const _ChapterTile({
    required this.chapter,
    this.title,
    this.session = '',
    this.icon,
  });

  final AdhkarChapter chapter;

  /// The name shown when a chapter is opened under more than one name: the
  /// morning and the evening reading of the same texts.
  final String? title;
  final String session;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.strings;
    return SectionCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AdhkarChapterPage(
            title: title ?? chapter.title,
            items: chapter.items,
            session: session,
          ),
        ),
      ),
      child: Row(
        children: [
          if (icon != null || chapter.isDaily)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: Space.s),
              child: Icon(
                icon ?? Icons.wb_sunny_outlined,
                size: 18,
                color: theme.colorScheme.secondary,
              ),
            ),
          Expanded(
            child: Text(
              title ?? chapter.title,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(width: Space.s),
          Text(
            Numerals.count(chapter.items.length, isArabic: strings.isArabic),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: Space.xs),
          Icon(
            Icons.chevron_right,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

/// One chapter: its adhkar, each with its own counter.
class AdhkarChapterPage extends ConsumerStatefulWidget {
  const AdhkarChapterPage({
    super.key,
    required this.title,
    required this.items,
    this.session = '',
  });

  final String title;
  final List<Dhikr> items;

  /// The session these counters belong to. Empty for a chapter read once.
  final String session;

  @override
  ConsumerState<AdhkarChapterPage> createState() => _AdhkarChapterPageState();
}

class _AdhkarChapterPageState extends ConsumerState<AdhkarChapterPage> {
  double _fontSize = 18;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final counts = ref.watch(adhkarDayProvider).value ?? const <String, int>{};
    final favourites =
        ref.watch(adhkarFavouritesProvider).value ?? const <String>{};
    final done = widget.items
        .where(
          (item) =>
              (counts[WorshipRepository.sessionKey(item.id, widget.session)] ??
                  0) >=
              item.repeat,
        )
        .length;
    final total = widget.items.length;

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      // The app bar covers the status bar; this covers a landscape cutout on
      // either side, which the app bar does not. Top and bottom stay off so
      // the layout is the same as before.
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListView(
          padding: EdgeInsetsDirectional.only(
            start: Space.m,
            top: Space.m,
            end: Space.m,
            bottom: MediaQuery.paddingOf(context).bottom + Space.l,
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${strings.t(L.dayProgress)} · $done ${strings.t(L.ofTotal)} $total',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: total == 0 ? 0 : done / total,
                          minHeight: 6,
                          backgroundColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: strings.t(L.fontSmaller),
                  onPressed: _fontSize <= 14
                      ? null
                      : () => setState(() => _fontSize -= 2),
                  icon: const Icon(Icons.text_decrease),
                ),
                IconButton(
                  tooltip: strings.t(L.fontBigger),
                  onPressed: _fontSize >= 30
                      ? null
                      : () => setState(() => _fontSize += 2),
                  icon: const Icon(Icons.text_increase),
                ),
              ],
            ),
            const SizedBox(height: Space.m),
            for (final item in widget.items) ...[
              _DhikrCard(
                dhikr: item,
                count:
                    counts[WorshipRepository.sessionKey(
                      item.id,
                      widget.session,
                    )] ??
                    0,
                session: widget.session,
                fontSize: _fontSize,
                isFavourite: favourites.contains(item.id),
              ),
              const SizedBox(height: Space.m),
            ],
          ],
        ),
      ),
    );
  }
}

class _DhikrCard extends ConsumerWidget {
  const _DhikrCard({
    required this.dhikr,
    required this.count,
    required this.session,
    required this.fontSize,
    required this.isFavourite,
  });

  final Dhikr dhikr;
  final int count;
  final String session;
  final double fontSize;
  final bool isFavourite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final complete = count >= dhikr.repeat;
    final remaining = (dhikr.repeat - count).clamp(0, dhikr.repeat);

    return InkWell(
      onTap: complete
          ? null
          : () => ref
                .read(worshipRepositoryProvider)
                .incrementDhikr(
                  dhikr.id,
                  ref.read(todayProvider),
                  session: session,
                ),
      borderRadius: Radii.cardBorder,
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: Radii.cardBorder,
          border: Border.all(
            color: complete
                ? theme.colorScheme.secondary
                : theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
            width: complete ? 1.4 : 1,
          ),
        ),
        padding: const EdgeInsets.all(Space.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              dhikr.text,
              textAlign: TextAlign.start,
              textDirection: TextDirection.rtl,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontSize: fontSize,
                height: 1.95,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (dhikr.grade.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: Space.s),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.s,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.12,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        dhikr.grade,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    if (dhikr.grader.isNotEmpty) ...[
                      const SizedBox(width: Space.s),
                      Expanded(
                        child: Text(
                          dhikr.grader,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            if (dhikr.source.isNotEmpty) _DhikrFootnote(text: dhikr.source),
            const SizedBox(height: Space.m),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.s,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'x${dhikr.repeat}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                ),
                const SizedBox(width: Space.s),
                const Spacer(),
                IconButton(
                  tooltip: strings.t(L.addToTasbeeh),
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    await ref
                        .read(worshipRepositoryProvider)
                        .addCounter(
                          dhikrId: dhikr.id,
                          body: dhikr.text,
                          target: dhikr.repeat == 0 ? null : dhikr.repeat,
                        );
                    if (!context.mounted) return;
                    showToast(context, strings.t(L.addedToTasbeeh));
                  },
                  icon: Icon(
                    Icons.exposure_plus_1,
                    size: 20,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                IconButton(
                  tooltip: strings.t(L.favouritesOnly),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => ref
                      .read(worshipRepositoryProvider)
                      .toggleFavourite(dhikr.id),
                  icon: Icon(
                    isFavourite ? Icons.star : Icons.star_outline,
                    size: 20,
                    color: isFavourite
                        ? theme.colorScheme.secondary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.s),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: dhikr.repeat == 0
                          ? 0
                          : (count / dhikr.repeat).clamp(0, 1),
                      minHeight: 6,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                    ),
                  ),
                ),
                const SizedBox(width: Space.m),
                FilledButton.tonalIcon(
                  onPressed: complete
                      ? null
                      : () => ref
                            .read(worshipRepositoryProvider)
                            .incrementDhikr(
                              dhikr.id,
                              ref.read(todayProvider),
                              session: session,
                            ),
                  icon: Icon(complete ? Icons.check : Icons.add, size: 18),
                  label: Text(
                    complete
                        ? strings.t(L.completedToday)
                        : '${strings.t(L.remainingCount)} $remaining',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The book prints a takhrij under each dhikr. It sits behind one small line so
/// the page stays readable, and a dhikr the book gives no reference for shows
/// nothing at all rather than an empty row.
class _DhikrFootnote extends StatefulWidget {
  const _DhikrFootnote({required this.text});

  final String text;

  @override
  State<_DhikrFootnote> createState() => _DhikrFootnoteState();
}

class _DhikrFootnoteState extends State<_DhikrFootnote> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.strings;
    final colour = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _open = !_open),
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.menu_book_outlined, size: 14, color: colour),
                const SizedBox(width: 6),
                Text(
                  strings.t(L.dhikrFootnote),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: colour,
                  ),
                ),
                Icon(
                  _open ? Icons.expand_less : Icons.expand_more,
                  size: 16,
                  color: colour,
                ),
              ],
            ),
          ),
        ),
        if (_open)
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 4),
            child: Text(
              widget.text,
              textAlign: TextAlign.start,
              textDirection: TextDirection.rtl,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                height: 1.7,
                color: colour,
              ),
            ),
          ),
      ],
    );
  }
}
