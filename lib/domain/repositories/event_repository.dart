import '../models/calendar_event.dart';

abstract class EventRepository {
  /// Events that overlap [from]..[to], ordered by start.
  Stream<List<CalendarEvent>> watchRange(DateTime from, DateTime to);

  Future<CalendarEvent?> findById(String id);

  Future<void> save(CalendarEvent event);

  Future<void> delete(String id);
}
