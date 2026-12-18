import '../../core/brand/brand.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../common/page_scaffold.dart';
import 'adhkar_tab.dart';
import 'prayer_tab.dart';
import 'tasbeeh_tab.dart';

/// Adhkar and tasbeeh in one section with two tabs, the same shape as notes and
/// tasks so the app feels like one app.
class WorshipPage extends ConsumerStatefulWidget {
  const WorshipPage({super.key});

  @override
  ConsumerState<WorshipPage> createState() => _WorshipPageState();
}

class _WorshipPageState extends ConsumerState<WorshipPage>
    with SingleTickerProviderStateMixin {
  late final TabController _controller = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    return PageScaffold(
      title: strings.t(L.adhkar),
      child: Column(
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TabBar(
              controller: _controller,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              dividerColor: Colors.transparent,
              labelColor: theme.colorScheme.secondary,
              unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
              indicatorColor: theme.colorScheme.secondary,
              indicatorSize: TabBarIndicatorSize.label,
              labelStyle: const TextStyle(
                fontFamily: Brand.fontLatin,
                fontFamilyFallback: Brand.fontFallback,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
              tabs: [
                Tab(text: strings.t(L.adhkarTab)),
                Tab(text: strings.t(L.tasbeehTab)),
                Tab(text: strings.t(L.prayerTab)),
              ],
            ),
          ),
          const SizedBox(height: Space.s),
          Expanded(
            child: TabBarView(
              controller: _controller,
              children: const [AdhkarTab(), TasbeehTab(), PrayerTab()],
            ),
          ),
        ],
      ),
    );
  }
}
