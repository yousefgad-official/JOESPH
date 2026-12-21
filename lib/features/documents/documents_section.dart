import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../../design/design.dart';
import 'documents_page.dart';
import 'reading_page.dart';

/// The documents entry holds two things: the files the user added, and the
/// books they read. They are different enough to need their own screens, so
/// the section switches between them instead of stacking both.
class DocumentsSection extends StatefulWidget {
  const DocumentsSection({super.key});

  @override
  State<DocumentsSection> createState() => _DocumentsSectionState();
}

class _DocumentsSectionState extends State<DocumentsSection> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    // The section builds its own page root, so it owns the status-bar inset:
    // without it the tabs started at y=0 and sat under the clock and battery.
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: Layout.screen,
            end: Layout.screen,
            top: Space.s,
          ),
          child: AppSegmentedTabs(
            expanded: true,
            index: _tab,
            onChanged: (index) => setState(() => _tab = index),
            items: [strings.t(L.documentsTab), strings.t(L.readingTab)],
          ),
        ),
        const SizedBox(height: Space.s),
        Expanded(
          child: IndexedStack(
            index: _tab,
            children: const [DocumentsPage(), ReadingPage(embedded: true)],
          ),
        ),
        ],
      ),
    );
  }
}
