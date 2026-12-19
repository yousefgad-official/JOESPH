import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/notifications/medication_reminders.dart';
import 'package:joesph/core/notifications/notification_service.dart';
import 'package:joesph/core/notifications/reminder_scheduler.dart';
import 'package:joesph/domain/models/medication.dart';

class FakeScheduler implements ReminderScheduler {
  final List<String> calls = <String>[];
  final List<String> bodies = <String>[];

  @override
  Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    required NotificationKind kind,
  }) async {
    calls.add('schedule $id $hour:$minute $title');
    bodies.add(body);
  }

  @override
  Future<void> scheduleOnce({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    required NotificationKind kind,
  }) async {
    calls.add('once $id $when $title');
  }

  @override
  Future<void> cancel(int id) async => calls.add('cancel $id');
}

void main() {
  late FakeScheduler scheduler;
  late MedicationReminders reminders;
  final today = DateTime(2026, 12, 18, 10);

  setUp(() {
    scheduler = FakeScheduler();
    reminders = MedicationReminders(scheduler);
  });

  Medication medicine({
    bool active = true,
    DateTime? endDate,
    List<String> times = const ['08:00', '20:00'],
  }) => Medication(
    id: 'm1',
    name: 'أموكسيسيلين',
    times: times,
    startDate: DateTime(2026, 12, 1),
    endDate: endDate,
    active: active,
    createdAt: DateTime(2026, 12, 1),
  );

  String message(Medication medication, String slot) =>
      '${medication.name} · $slot';

  test('an active medicine gets one daily alarm per time', () async {
    await reminders.sync([medicine()], message: message, now: today);

    expect(scheduler.calls, [
      'schedule ${medicationReminderId('m1', '08:00')} 8:0 أموكسيسيلين',
      'schedule ${medicationReminderId('m1', '20:00')} 20:0 أموكسيسيلين',
    ]);
  });

  test('a medicine that is switched off has its alarms cancelled', () async {
    await reminders.sync([medicine(active: false)], message: message, now: today);

    expect(scheduler.calls, [
      'cancel ${medicationReminderId('m1', '08:00')}',
      'cancel ${medicationReminderId('m1', '20:00')}',
    ]);
  });

  test('a course that has ended stops ringing', () async {
    await reminders.sync(
      [medicine(endDate: DateTime(2026, 12, 17))],
      message: message,
      now: today,
    );

    expect(scheduler.calls.every((call) => call.startsWith('cancel')), isTrue);
    expect(scheduler.calls, hasLength(2));
  });

  test('removing a medicine cancels every alarm it had', () async {
    await reminders.cancelFor(medicine());

    expect(scheduler.calls, [
      'cancel ${medicationReminderId('m1', '08:00')}',
      'cancel ${medicationReminderId('m1', '20:00')}',
    ]);
  });

  group('the words the device shows', () {
    Medication dosed() => Medication(
      id: 'm1',
      name: 'فيتامين د',
      dose: '50000',
      times: const ['08:00'],
      startDate: DateTime(2026, 12, 1),
      active: true,
      createdAt: DateTime(2026, 12, 1),
    );

    test('an Arabic app reads the dose time in Arabic-Indic digits', () {
      final text = medicationReminderMessage(dosed(), '08:00', isArabic: true);

      expect(text, contains('٠٨:٠٠'));
      expect(text, isNot(contains('08:00')));
      // The dose is a number the user reads too, so it goes the same way.
      expect(text, contains('٥٠٠٠٠'));
    });

    test('an English app keeps the digits Latin', () {
      final text = medicationReminderMessage(dosed(), '08:00', isArabic: false);

      expect(text, contains('08:00'));
      expect(text, contains('50000'));
    });

    test('a medicine with no dose says just the name and the time', () {
      final text = medicationReminderMessage(medicine(), '20:00', isArabic: true);

      expect(text, 'أموكسيسيلين · ٢٠:٠٠');
    });

    test('sync hands that same text to the scheduler', () async {
      await reminders.sync(
        [medicine()],
        message: (medication, slot) =>
            medicationReminderMessage(medication, slot, isArabic: true),
        now: today,
      );

      expect(scheduler.bodies, ['أموكسيسيلين · ٠٨:٠٠', 'أموكسيسيلين · ٢٠:٠٠']);
    });
  });
}
