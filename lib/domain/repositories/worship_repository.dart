import '../models/tasbeeh.dart';

/// Adhkar progress, favourites and the tasbeeh counter. Everything is local.
abstract class WorshipRepository {
  /// Counts per dhikr id for one day.
  Stream<Map<String, int>> watchDay(DateTime day);

  Stream<Set<String>> watchFavourites();

  Future<void> incrementDhikr(String dhikrId, DateTime day);

  Future<void> resetDay(DateTime day);

  Future<void> toggleFavourite(String dhikrId);

  Stream<TasbeehState> watchTasbeeh();

  Future<void> setTarget(int target);

  /// Adds one to the counter, closing a session when the target is reached.
  Future<TasbeehState> incrementTasbeeh();

  Future<void> resetTasbeeh();

  Stream<List<TasbeehSession>> watchSessions({int limit = 10});
}
