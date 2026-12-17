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
      final theme = Theme.of(sheetContext);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.m,
            vertical: Space.s,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final section in AppSection.values)
                if (section != AppSection.home &&
                    section != AppSection.finance &&
                    section != AppSection.notes &&
                    section != AppSection.calendar)
                  ListTile(
                    shape: const RoundedRectangleBorder(
                      borderRadius: Radii.cardBorder,
                    ),
                    leading: Icon(section.icon),
                    title: Text(strings.t(section.labelKey)),
                    subtitle: section.phase > 1
                        ? Text(
                            '${strings.t('comingInPhase')} ${section.phase}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          )
                        : null,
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
