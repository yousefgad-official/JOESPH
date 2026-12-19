import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/notifications/medication_reminders.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/medication.dart';
import '../common/dialog_utils.dart';
import '../../design/design.dart';
import '../common/page_scaffold.dart';
import '../common/section_card.dart';

/// Medication schedules and dose logs. A reminder tool: the app never suggests
/// a dose, never changes one, and says so on the screen.
class MedicationPage extends ConsumerWidget {
  const MedicationPage({super.key});

  String _key(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  Future<void> addMedication(BuildContext context, WidgetRef ref) async {
    final strings = context.strings;
    final name = TextEditingController();
    final dose = TextEditingController();
    final times = TextEditingController(text: '08:00, 20:00');
    final stock = TextEditingController();
    final refill = TextEditingController(text: '3');
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.t(L.newMedication)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: InputDecoration(labelText: strings.t(L.medicationName)),
              ),
              const SizedBox(height: Space.m),
              TextField(
                controller: dose,
                decoration: InputDecoration(labelText: strings.t(L.medicationDose)),
              ),
              const SizedBox(height: Space.m),
              TextField(
                controller: times,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: strings.t(L.medicationTimes),
                  helperText: strings.t(L.medicationTimesHint),
                ),
              ),
              const SizedBox(height: Space.m),
              TextField(
                controller: stock,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: strings.t(L.medicationStock),
                ),
              ),
              const SizedBox(height: Space.m),
              TextField(
                controller: refill,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: strings.t(L.medicationRefillAt),
                ),
              ),
            ],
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

    if (saved != true) {
      releaseControllers([name, dose, times, stock, refill]);
      return;
    }

    final slots = times.text
        .split(RegExp('[,\\s]+'))
        .where((slot) => RegExp(r'^\d{1,2}:\d{2}$').hasMatch(slot))
        .map((slot) {
          final parts = slot.split(':');
          return '${parts[0].padLeft(2, '0')}:${parts[1]}';
        })
        .toSet()
        .toList()
      ..sort();

    if (name.text.trim().isEmpty || slots.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(strings.t(L.medicationTimesHint))),
        );
      }
      releaseControllers([name, dose, times, stock, refill]);
      return;
    }

    final isArabic = strings.isArabic;
    await ref.read(medicationRepositoryProvider).saveMedication(
      Medication(
        id: const Uuid().v4(),
        name: name.text.trim(),
        dose: dose.text.trim().isEmpty ? null : dose.text.trim(),
        times: slots,
        startDate: DateTime.now(),
        stockCount: int.tryParse(stock.text.trim()),
        refillAt: int.tryParse(refill.text.trim()) ?? 3,
        createdAt: DateTime.now(),
      ),
    );
    releaseControllers([name, dose, times, stock, refill]);
    unawaited(_syncReminders(ref, isArabic));
  }

  /// Keeps the device's alarms in step with the medicine list. A reminder that
  /// cannot be scheduled must never undo or block what the user just saved.
  Future<void> _syncReminders(WidgetRef ref, bool isArabic) async {
    // Read from the container once, up front: this runs unawaited, and the
    // page can be gone by the time the stream answers. Touching `ref` after
    // that throws, which is how an unawaited sync turns into an error nobody
    // sees.
    final failure = ref.read(medicationReminderFailureProvider.notifier);
    final scheduler = ref.read(reminderSchedulerProvider);
    final repository = ref.read(medicationRepositoryProvider);
    try {
      final medications = await repository.watchMedications().first;
      await MedicationReminders(scheduler).sync(
        medications,
        message: (medication, slot) =>
            medicationReminderMessage(medication, slot, isArabic: isArabic),
      );
      failure.set(false);
    } catch (error, stack) {
      // The medicine is saved and stays on screen; the alarm is not on the
      // device. That is the user's problem, not a detail to swallow: a dose
      // that will not ring has to be said out loud, once, on the screen.
      debugPrint('medication reminders could not be scheduled: $error\n$stack');
      failure.set(true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final today = ref.watch(medicationTodayProvider);
    final reminderFailed = ref.watch(medicationReminderFailureProvider);
    final now = DateTime.now();
    final todayKey = _key(now);

    return PageScaffold(
      title: strings.t(L.health),
      subtitle: strings.t(L.medicationDisclaimer),
      actions: [
        AppButton(
          label: strings.t(L.newMedication),
          icon: Icons.add,
          size: AppButtonSize.sm,
          onPressed: () => addMedication(context, ref),
        ),
      ],
      child: today.isEmpty
          ? Center(
              // One offer to add a medicine, in the header. The empty card used
              // to repeat the same button, so the screen asked twice.
              child: AppEmptyState(
                icon: Icons.medication_outlined,
                title: strings.t(L.emptyMedications),
                message: strings.t(L.emptyMedicationsHint),
              ),
            )
          : ListView.separated(
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom + 112,
              ),
              itemCount: today.length + (reminderFailed ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(height: Space.s),
              itemBuilder: (context, index) {
                if (reminderFailed && index == 0) {
                  return _ReminderFailedCard(
                    message: strings.t(L.medicationReminderFailed),
                    retryLabel: strings.t(L.retry),
                    onRetry: () =>
                        unawaited(_syncReminders(ref, strings.isArabic)),
                  );
                }
                final entry = today[index - (reminderFailed ? 1 : 0)];
                final medication = entry.medication;
                return SectionCard(
                  padding: const EdgeInsets.all(Space.m),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  medication.name,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${medication.dose ?? ''}'
                                  '${medication.dose == null ? '' : ' · '}'
                                  '${Numerals.of(strings.t(L.medicationAdherence), isArabic: strings.isArabic)} '
                                  '${Numerals.of('${entry.adherencePercent}%', isArabic: strings.isArabic)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 11,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: medication.active,
                            onChanged: (value) async {
                              final isArabic = strings.isArabic;
                              await ref
                                  .read(medicationRepositoryProvider)
                                  .setActive(medication.id, value);
                              // Off means the alarms go with it, so switching a
                              // medicine back on has to put them back. Not
                              // awaited: the notification plugin can take a
                              // moment, and the switch must not wait on it.
                              unawaited(_syncReminders(ref, isArabic));
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.s),
                      Wrap(
                        spacing: Space.s,
                        runSpacing: Space.s,
                        children: [
                          for (final slot in medication.times)
                            FilterChip(
                              label: Text(
                                Numerals.of(slot,
                                    isArabic: strings.isArabic),
                                style: const TextStyle(
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              selected: entry.taken.contains(slot),
                              avatar: entry.skipped.contains(slot)
                                  ? Icon(Icons.block,
                                      size: 16, color: theme.colorScheme.error)
                                  : null,
                              // Tapping a recorded dose clears the answer: it
                              // used to record "skipped" instead, so undoing a
                              // tap turned a taken dose into a missed one.
                              onSelected: (selected) {
                                final repository = ref.read(
                                  medicationRepositoryProvider,
                                );
                                if (selected) {
                                  repository.recordDose(
                                    medicationId: medication.id,
                                    day: todayKey,
                                    slot: slot,
                                    status: DoseStatus.taken,
                                  );
                                } else {
                                  repository.clearDose(
                                    medication.id,
                                    todayKey,
                                    slot,
                                  );
                                }
                              },
                            ),
                        ],
                      ),
                      if (medication.needsRefill) ...[
                        const SizedBox(height: Space.s),
                        Row(
                          children: [
                            Icon(Icons.inventory_2_outlined,
                                size: 16, color: theme.colorScheme.error),
                            const SizedBox(width: 6),
                            Text(
                              '${strings.t(L.medicationRefill)} '
                              '${medication.stockCount ?? 0}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 11,
                                color: theme.colorScheme.error,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
    );
  }
}

/// Said once, at the top of the list, when the device alarms could not be set.
/// The medicine is saved either way, so this never blocks or undoes the save;
/// it just refuses to let a dose go quiet without the user knowing.
class _ReminderFailedCard extends StatelessWidget {
  const _ReminderFailedCard({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      padding: const EdgeInsets.all(Space.m),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.notifications_off_outlined,
              color: theme.colorScheme.error, size: 20),
          const SizedBox(width: Space.s),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: Space.s),
          AppButton(
            label: retryLabel,
            size: AppButtonSize.sm,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
