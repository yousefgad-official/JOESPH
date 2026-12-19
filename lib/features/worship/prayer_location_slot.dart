import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';

/// The reserved slot for "use my location" on the prayer screen.
///
/// It is laid out now, in the place it will occupy, so the day location
/// permission is agreed the control replaces this block without the card
/// changing shape. Until then it says what it needs and stays inert: it is not
/// a button that does nothing.
class PrayerLocationSlot extends StatelessWidget {
  const PrayerLocationSlot({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final c = context.colors;
    return Semantics(
      enabled: false,
      label: strings.t(L.prayerUseMyLocation),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.m,
          vertical: Space.m,
        ),
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(color: c.border),
        ),
        child: Row(
          children: [
            Icon(Icons.my_location, size: 18, color: c.textSecondary),
            const SizedBox(width: Space.s),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.t(L.prayerUseMyLocation),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    strings.t(L.prayerUseMyLocationWhy),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      height: 1.5,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
