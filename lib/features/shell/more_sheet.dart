import 'package:material_ui/material_ui.dart';

import '../../app/sections.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/tokens.dart';

/// The full section list on a phone, where the bottom bar only carries the
/// destinations a thumb reaches most often.
Future<void> showMoreSheet(
  BuildContext context,
  ValueChanged<AppSection> onSelect,
) {
  final strings = context.strings;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.m,
            vertical: Space.s,
          ),
          // Every section but home, in a list that scrolls: ten rows do not
          // fit a short phone, and a section that cannot be reached from the
          // bar has to be reachable from here.
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final section in AppSection.values)
                // Home and the adhkar have their own place on the bar; a
                // section in two places is a section the user has to guess
                // about.
                if (section != AppSection.home && section != AppSection.adhkar)
                  ListTile(
                    shape: const RoundedRectangleBorder(
                      borderRadius: Radii.cardBorder,
                    ),
                    leading: Icon(section.icon),
                    title: Text(strings.t(section.labelKey)),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      onSelect(section);
                    },
                  ),
            ],
          ),
        ),
      );
    },
  );
}
