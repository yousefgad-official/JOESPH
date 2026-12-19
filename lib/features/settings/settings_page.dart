import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/settings/data_wipe.dart';
import '../../core/brand/brand.dart';
import '../../core/format/money.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/lock/biometric.dart';
import '../../core/lock/pin_lock.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/notifications/reminder_resync.dart';
import '../../core/notifications/reminder_scheduler.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/app_settings.dart';
import '../agent/agent_page.dart';
import '../common/brand_mark.dart';
import '../common/dialog_utils.dart';
import '../../design/app_card.dart';
import '../../design/app_list_tile.dart';
import '../../design/app_scaffold.dart';
import '../common/section_card.dart';
import 'text_size_control.dart';
import 'audit_section.dart';
import 'backup_section.dart';
import '../common/toast.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final settings =
        ref.watch(settingsProvider).value ?? const AppSettings();
    final repository = ref.read(settingsRepositoryProvider);

    return AppPage(
      header: AppPageHeader(
        title: strings.t('settings'),
        subtitle: strings.t(S.setSubtitle),
      ),
      children: [
        _section(
          context,
          S.setAccount,
          Column(
            children: [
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
                      // The Arabic symbol belongs on an Arabic screen only.
                      // An English screen names the currency by its code.
                      child: Text(
                        strings.isArabic
                            ? '$currency · ${Money.currencySymbols[currency] ?? ''}'
                            : currency,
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
              const SizedBox(height: Space.s),
              _unavailable(context, S.setProfileWhy),
            ],
          ),
        ),
        _section(context, S.setJoe, _unavailable(context, S.setJoeWhy)),
        _section(context, S.setModels, _unavailable(context, S.setModelsWhy)),
        _section(context, S.setMemory, _unavailable(context, S.setMemoryWhy)),
        _section(
          context,
          S.setAgentPerms,
          AppListTile(
            title: strings.t(S.agentPermissions),
            subtitle: strings.t(S.agentSubtitle),
            icon: Icons.hub_outlined,
            iconColor: context.colors.brand,
            showChevron: true,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AgentPage()),
            ),
          ),
        ),
        _section(
          context,
          S.setIntegrations,
          _unavailable(context, S.setIntegrationsWhy),
        ),
        _section(context, S.setVoice, _unavailable(context, S.setVoiceWhy)),
        _section(
          context,
          S.setNotifications,
          const _ReminderSection(),
        ),
        _section(
          context,
          S.setLanguage,
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: 'ar', label: Text(strings.t('arabic'))),
              ButtonSegment(value: 'en', label: Text(strings.t('english'))),
            ],
            selected: {settings.languageCode},
            onSelectionChanged: (selection) => repository.write(
              settings.copyWith(languageCode: selection.first),
            ),
          ),
        ),
        _section(
          context,
          S.setAppearance,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              TextSizeControl(
                value: settings.textScale,
                onChanged: (value) =>
                    repository.write(settings.copyWith(textScale: value)),
              ),
              const SizedBox(height: Space.m),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: settings.calendarHijri,
                onChanged: (value) => repository.write(
                  settings.copyWith(calendarHijri: value),
                ),
                title: Text(strings.t(L.calendarHijri)),
                subtitle: Text(
                  strings.t(L.hijriNote),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        _section(
          context,
          S.setSecurity,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _LockSection(),
              const Divider(height: Space.xl),
              const AuditSection(),
            ],
          ),
        ),
        _section(
          context,
          S.setStorage,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BackupSection(),
              const SizedBox(height: Space.l),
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
                      strings.t(L.privacyNote),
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
        _section(context, S.setApi, _unavailable(context, S.setApiWhy)),
        _section(
          context,
          S.setAbout,
          Column(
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
                '\u00a9 ${Brand.releaseYear} ${Brand.name} \u2014 '
                '${strings.t('rights')}',
                textDirection: TextDirection.ltr,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// One titled card. The order of these cards is the order of the sections in
  /// the brief, so a reader can find a section where it is expected.
  Widget _section(BuildContext context, String titleKey, Widget child) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.l),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.strings.t(titleKey),
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: Space.m),
            child,
          ],
        ),
      ),
    );
  }

  /// A section the app has nothing behind yet. It says so and says why, rather
  /// than showing a screen that pretends to work.
  Widget _unavailable(BuildContext context, String reasonKey) {
    final theme = Theme.of(context);
    final c = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.schedule_rounded, size: 18, color: c.textTertiary),
        const SizedBox(width: Space.s),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.strings.t(S.setNotAvailable),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                context.strings.t(reasonKey),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: c.textTertiary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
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
    await DataWipe(
      ref.read(settingsRepositoryProvider),
      ref.read(assistantKeyStoreProvider),
    ).run();
    await ref.read(categoryRepositoryProvider).ensureDefaults();
    await ref.read(auditRepositoryProvider).record(
      'data.deleteAll',
      strings.t(L.auditAllDeleted),
    );
    if (!context.mounted) return;
    showToast(context, strings.t('deletedItem'));
  }
}

/// Set, change or remove the app lock.
class _LockSection extends ConsumerWidget {
  Future<void> _setPin(BuildContext context, WidgetRef ref) async {
    final strings = context.strings;
    final settings = ref.read(settingsProvider).value;
    if (settings == null) return;
    final pin = TextEditingController();
    final again = TextEditingController();
    String? error;
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(strings.t(L.lockSection)),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 340),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: pin,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: strings.t(L.lockPinPrompt),
                    ),
                  ),
                  const SizedBox(height: Space.m),
                  TextField(
                    controller: again,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: strings.t(L.lockPinAgain),
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: Space.s),
                    Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(strings.t(L.cancel)),
            ),
            FilledButton(
              onPressed: () {
                if (!PinLock.isAcceptable(pin.text)) {
                  setState(() => error = strings.t(L.lockPinShort));
                  return;
                }
                if (pin.text != again.text) {
                  setState(() => error = strings.t(L.backupPasswordMismatch));
                  return;
                }
                Navigator.of(context).pop(true);
              },
              child: Text(strings.t(L.save)),
            ),
          ],
        ),
      ),
    );
    if (result == true && context.mounted) {
      final lock = PinLock.create(pin.text);
      await ref.read(settingsRepositoryProvider).write(
        settings.copyWith(pinHash: lock.hash, pinSalt: lock.salt),
      );
      await ref.read(auditRepositoryProvider).record(
        'lock.set',
        strings.t(L.auditLockSet),
      );
      if (context.mounted) showToast(context, strings.t(L.lockEnabled));
    }
    releaseControllers([pin, again]);
  }

  Future<void> _removePin(BuildContext context, WidgetRef ref) async {
    final strings = context.strings;
    final settings = ref.read(settingsProvider).value;
    if (settings?.pinHash == null) return;
    final pin = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.t(L.lockRemove)),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 260),
          child: SingleChildScrollView(
            child: TextField(
              controller: pin,
              obscureText: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: strings.t(L.lockHint),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.t(L.cancel)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.t(L.save)),
          ),
        ],
      ),
    );
    if (result == true && context.mounted) {
      final lock = PinLock(hash: settings!.pinHash!, salt: settings.pinSalt!);
      if (!lock.matches(pin.text)) {
        if (context.mounted) showToast(context, strings.t(L.lockPinWrong));
      } else {
        await ref
            .read(settingsRepositoryProvider)
            .write(settings.copyWith(clearLock: true));
        await ref.read(auditRepositoryProvider).record(
          'lock.remove',
          strings.t(L.auditLockRemoved),
        );
        if (context.mounted) showToast(context, strings.t(L.lockDisabled));
      }
    }
    releaseControllers([pin]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider).value;
    final hasLock = settings?.hasLock ?? false;
    return SectionCard(
      title: strings.t(L.lockSection),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                hasLock ? Icons.lock : Icons.lock_open,
                size: 16,
                color: hasLock
                    ? theme.colorScheme.secondary
                    : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.t(L.lockNote),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                    height: 1.5,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          OutlinedButton.icon(
            onPressed: () => _setPin(context, ref),
            icon: const Icon(Icons.pin_outlined, size: 18),
            label: Text(
              strings.t(hasLock ? L.lockChange : L.lockSet),
            ),
          ),
          if (hasLock) ...[
            const SizedBox(height: Space.s),
            OutlinedButton.icon(
              onPressed: () => _removePin(context, ref),
              icon: const Icon(Icons.lock_open, size: 18),
              label: Text(strings.t(L.lockRemove)),
            ),
            FutureBuilder<bool>(
              future: Biometric.isAvailable(),
              builder: (context, snapshot) {
                final available = snapshot.data ?? false;
                return SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: available && (settings?.biometricEnabled ?? false),
                  onChanged: available
                      ? (value) => ref
                            .read(settingsRepositoryProvider)
                            .write(
                              settings!.copyWith(biometricEnabled: value),
                            )
                      : null,
                  title: Text(strings.t(L.lockBiometricOn)),
                  subtitle: available
                      ? null
                      : Text(
                          strings.t(L.lockBiometricUnavailable),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// What the device should alert about. Each switch writes the choice and then
/// hands the new set to the operating system straight away, so turning one on
/// does not wait for the next launch to take effect.
class _ReminderSection extends ConsumerWidget {
  const _ReminderSection();

  Future<void> _apply(
    WidgetRef ref,
    AppSettings next,
    AppStrings strings,
  ) async {
    await ref.read(settingsRepositoryProvider).write(next);
    if (next.prayerReminders || next.adhkarReminders) {
      // The alerts cannot show without the system permission, so ask for it
      // while the user is looking at the switch they just turned on.
      unawaited(NotificationService.request());
    }
    try {
      await ReminderSync(const DeviceReminderScheduler()).syncAll(
        settings: next,
        medications: await ref
            .read(medicationRepositoryProvider)
            .watchMedications()
            .first,
        habits: await ref.read(habitRepositoryProvider).watchHabits().first,
        strings: strings,
      );
    } catch (_) {
      // The switch keeps its new state; the next launch tries again.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final note = theme.textTheme.bodySmall?.copyWith(
      fontSize: 11,
      color: theme.colorScheme.onSurfaceVariant,
    );
    return SectionCard(
      title: strings.t(L.prayerTab),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: settings.prayerReminders,
            onChanged: (value) => _apply(
              ref,
              settings.copyWith(prayerReminders: value),
              strings,
            ),
            title: Text(strings.t(L.prayerReminders)),
            subtitle: Text(strings.t(L.prayerRemindersNote), style: note),
          ),
          const Divider(height: Space.l),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: settings.adhkarReminders,
            onChanged: (value) => _apply(
              ref,
              settings.copyWith(adhkarReminders: value),
              strings,
            ),
            title: Text(strings.t(L.adhkarReminders)),
            subtitle: Text(strings.t(L.adhkarRemindersNote), style: note),
          ),
        ],
      ),
    );
  }
}
