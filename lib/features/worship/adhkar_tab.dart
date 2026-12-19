import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/adhkar.dart';
import '../../design/design.dart';
import '../common/section_card.dart';
import '../common/toast.dart';
import 'adhkar_content.dart';

/// The daily adhkar list: choose a time of day, read, and count each item off.
class AdhkarTab extends ConsumerStatefulWidget {
  const AdhkarTab({super.key});

  @override
  ConsumerState<AdhkarTab> createState() => _AdhkarTabState();
}

class _AdhkarTabState extends ConsumerState<AdhkarTab> {
  String _groupId = AdhkarLibrary.groups.first.id;
  bool _favouritesOnly = false;
  double _fontSize = 18;
  bool _noticeOpen = false;
  String _query = '';
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Dhikr> _visibleItems(Set<String> favourites) {
    final query = _query.trim();
    final source = _favouritesOnly
        ? AdhkarLibrary.all.where((item) => favourites.contains(item.id))
        : AdhkarLibrary.groups
              .firstWhere((group) => group.id == _groupId)
              .items;
    if (query.isEmpty) return source.toList();
    return source
        .where(
          (item) => item.text.contains(query) || item.source.contains(query),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final counts = ref.watch(adhkarDayProvider).value ?? const <String, int>{};
    final favourites =
        ref.watch(adhkarFavouritesProvider).value ?? const <String>{};
    final items = _visibleItems(favourites);
    final done = items
        .where((item) => (counts[item.id] ?? 0) >= item.repeat)
        .length;
    final total = items.length;

    return ListView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + 112,
      ),
      children: [
        // Collapsed to one line by default so the first dhikr and its counter
        // are on screen without scrolling; the full notice is one tap away.
        SectionCard(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.m,
            vertical: Space.s,
          ),
          onTap: () => setState(() => _noticeOpen = !_noticeOpen),
          child: Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 16,
                color: theme.colorScheme.secondary,
              ),
              const SizedBox(width: Space.s),
              Expanded(
                child: Text(
                  strings.t(L.adhkarReviewNotice),
                  maxLines: _noticeOpen ? null : 1,
                  overflow: _noticeOpen ? null : TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                    height: 1.5,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Icon(
                _noticeOpen ? Icons.expand_less : Icons.expand_more,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.m),
        // Two groups, two rows: the times of day are a category, favourites is
        // a filter. In one block the eye read them as six chips of one kind.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final group in AdhkarLibrary.groups) ...[
                AppChip(
                  label: strings.t(group.titleKey),
                  compact: true,
                  selected: !_favouritesOnly && _groupId == group.id,
                  onTap: () => setState(() {
                    _favouritesOnly = false;
                    _groupId = group.id;
                  }),
                ),
                const SizedBox(width: Space.s),
              ],
            ],
          ),
        ),
        const SizedBox(height: Space.s),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppChip(
            label: strings.t(L.favouritesOnly),
            icon: Icons.star_outline,
            compact: true,
            selected: _favouritesOnly,
            onTap: () => setState(() => _favouritesOnly = true),
          ),
        ),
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
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    // A word, not a slash: in RTL a slash flips the two numbers
                    // and reads as the wrong progress.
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
            const SizedBox(width: Space.s),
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
            IconButton(
              tooltip: strings.t(L.resetToday),
              onPressed: () async {
                await ref
                    .read(worshipRepositoryProvider)
                    .resetDay(ref.read(todayProvider));
                if (context.mounted) {
                  showToast(context, strings.t(L.resetToday));
                }
              },
              icon: const Icon(Icons.restart_alt),
            ),
          ],
        ),
        const SizedBox(height: Space.m),
        if (items.isEmpty)
          SectionCard(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.l),
                child: Text(
                  strings.t(L.favouritesOnly),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          )
        else
          for (final item in items) ...[
            _DhikrCard(
              dhikr: item,
              count: counts[item.id] ?? 0,
              fontSize: _fontSize,
              isFavourite: favourites.contains(item.id),
            ),
            const SizedBox(height: Space.m),
          ],
      ],
    );
  }
}

class _DhikrCard extends ConsumerWidget {
  const _DhikrCard({
    required this.dhikr,
    required this.count,
    required this.fontSize,
    required this.isFavourite,
  });

  final Dhikr dhikr;
  final int count;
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
                .incrementDhikr(dhikr.id, ref.read(todayProvider)),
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
              Expanded(
                child: Text(
                  dhikr.source,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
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
                          .incrementDhikr(dhikr.id, ref.read(todayProvider)),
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
