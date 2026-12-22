import '../format/numerals.dart';
import '../../domain/models/medication.dart';
import 'notification_service.dart'
    show NotificationKind, stableNotificationId;
import 'reminder_scheduler.dart';

/// The reminder held for one dose of one medicine. Stable, so saving the same
/// medicine again replaces its alert instead of stacking a second one.
int medicationReminderId(String medicationId, String slot) =>
    stableNotificationId('medication:$medicationId:$slot');

/// The words the device shows for one dose: the medicine, its dose if it has
/// one, and the time.
///
/// The time is a clock time the user reads, like a prayer time, so it is drawn
/// through [Numerals]: the notification and the screen it opens have to show
/// the same digits, and since the owner's decision of 22 December 2026 those
/// digits are Latin in both languages.
String medicationReminderMessage(
  Medication medication,
  String slot, {
  required bool isArabic,
}) {
  final dose = medication.dose;
  final text =
      '${medication.name}'
      '${dose == null || dose.isEmpty ? '' : ' · $dose'}'
      ' · $slot';
  return Numerals.of(text, isArabic: isArabic);
}

/// Turns the medicine list into the alarms the device holds.
///
/// A medicine that is switched off, or whose course has ended, has its alarms
/// cancelled: the reminder follows the schedule, it does not outlive it.
class MedicationReminders {
  const MedicationReminders(this._scheduler);

  final ReminderScheduler _scheduler;

  Future<void> sync(
    List<Medication> medications, {
    required String Function(Medication medication, String slot) message,
    DateTime? now,
  }) async {
    final today = now ?? DateTime.now();
    for (final medication in medications) {
      final due = medication.active && medication.scheduledOn(today);
      for (final slot in medication.times) {
        final id = medicationReminderId(medication.id, slot);
        if (!due) {
          await _scheduler.cancel(id);
          continue;
        }
        final parts = slot.split(':');
        final hour = int.tryParse(parts.first);
        final minute = parts.length > 1 ? int.tryParse(parts[1]) : null;
        if (hour == null || minute == null) continue;
        await _scheduler.scheduleDaily(
          id: id,
          title: medication.name,
          body: message(medication, slot),
          hour: hour,
          minute: minute,
          kind: NotificationKind.medication,
        );
      }
    }
  }

  /// Cancels every alarm a medicine had, for when it is removed entirely.
  Future<void> cancelFor(Medication medication) async {
    for (final slot in medication.times) {
      await _scheduler.cancel(medicationReminderId(medication.id, slot));
    }
  }
}
