import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/sections.dart';
import '../../core/brand/brand.dart';
import '../../core/format/money.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/app_settings.dart';
import '../common/brand_mark.dart';
import '../common/page_scaffold.dart';
import '../common/section_card.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final settings =
        ref.watch(settingsProvider).value ?? const AppSettings();
    final repository = ref.read(settingsRepositoryProvider);

    return PageScaffold(
      title: strings.t('settings'),
      child: ListView(
        padding: const EdgeInsets.only(bottom: Space.xl),
        children: [
          SectionCard(
            title: strings.t('appearance'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.t('language'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: Space.s),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: 'ar',
                      label: Text(strings.t('arabic')),
                    ),
                    ButtonSegment(
                      value: 'en',
                      label: Text(strings.t('english')),
                    ),
                  ],
                  selected: {settings.languageCode},
                  onSelectionChanged: (selection) => repository.write(
                    settings.copyWith(languageCode: selection.first),
                  ),
                ),
                const SizedBox(height: Space.l),
                Text(
                  strings.t('theme'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: Space.s),
                SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text(strings.t('themeSystem')),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text(strings.t('themeLight')),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text(strings.t('themeDark')),
                    ),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (selection) => repository.write(
                    settings.copyWith(themeMode: selection.first),
                  ),
                ),
                const SizedBox(height: Space.l),
                DropdownButtonFormField<String>(
                  initialValue: settings.currency,
                  decoration: InputDecoration(
                    labelText: strings.t('currency'),
                    prefixIcon: const Icon(Icons.payments_outlined),
                  ),
                  items: [
                    for (final currency in Money.supportedCurrencies)
                      DropdownMenuItem(
                        value: currency,
                        child: Text(
                          '$currency · ${Money.currencySymbols[currency] ?? ''}',
                          textDirection: TextDirection.ltr,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      repository.write(settings.copyWith(currency: value));
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.l),
          SectionCard(
            title: strings.t('aboutSection'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const BrandLogo(size: 56, radius: 14),
                    const SizedBox(width: Space.l),
                    Expanded(
                      child: BrandWordmark(
                        wordmarkSize: 26,
                        descriptorSize: 9,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        showTagline: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.l),
                Text(
                  strings.t('aboutBody'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: Space.l),
                Row(
                  children: [
                    Text(
                      strings.t('version'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${Brand.appVersion} (${Brand.buildNumber})',
                      textDirection: TextDirection.ltr,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const Divider(height: Space.xl),
                Text(
                  strings.t('developerCreditLabel'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: Space.s),
                const DeveloperCredit(alignment: TextAlign.start),
                const SizedBox(height: Space.m),
                Text(
                  '© ${Brand.releaseYear} ${Brand.name} — ${strings.t('rights')}',
                  textDirection: TextDirection.ltr,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.l),
          SectionCard(
            title: strings.t('dataSection'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 16,
                      color: context.colors.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        strings.t('privacyNote'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.l),
                OutlinedButton.icon(
                  onPressed: () => _confirmDeleteAll(context, ref),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.colors.danger,
                    side: BorderSide(
                      color: context.colors.danger.withValues(alpha: 0.4),
                    ),
                  ),
                  icon: const Icon(Icons.delete_forever_outlined, size: 18),
                  label: Text(strings.t('deleteAllData')),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.l),
          SectionCard(
            title: strings.t('roadmap'),
            child: Column(
              children: [
                for (final section in AppSection.values)
                  if (section.phase > 1)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Icon(
                            section.icon,
                            size: 18,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: Space.m),
                          Expanded(
                            child: Text(
                              strings.t(section.labelKey),
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          Chip(
                            label: Text(
                              '${strings.t('comingInPhase')} ${section.phase}',
                              style: const TextStyle(fontSize: 10),
                            ),
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteAll(BuildContext context, WidgetRef ref) async {
    final strings = context.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.t('deleteAllData')),
        content: Text(strings.t('deleteAllDataConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(settingsRepositoryProvider).deleteAllData();
    await ref.read(categoryRepositoryProvider).ensureDefaults();
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(strings.t('deletedItem'))));
  }
}
