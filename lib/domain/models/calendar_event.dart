/// An event on the calendar. Reminders are separate rows so one event can have
/// several alerts.
class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.title,
    this.notes,
    this.location,
    required this.startsAt,
    required this.endsAt,
    this.allDay = false,
    this.reminderMinutesBefore,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String? notes;
  final String? location;
  final DateTime startsAt;
  final DateTime endsAt;
  final bool allDay;

  /// Minutes before the start when the device should alert, or null for none.
  final int? reminderMinutesBefore;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool isOn(DateTime day) {
    final start = DateTime(startsAt.year, startsAt.month, startsAt.day);
    final end = DateTime(endsAt.year, endsAt.month, endsAt.day);
    final target = DateTime(day.year, day.month, day.day);
    return !target.isBefore(start) && !target.isAfter(end);
  }
}
