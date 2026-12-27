import '../models/custom_dhikr.dart';
import '../models/tasbeeh.dart';

/// Adhkar progress, favourites and the tasbeeh counter. Everything is local.
abstract class WorshipRepository {
  /// Counts per dhikr id for one day.
  ///
  /// A dhikr read in a named session (the morning adhkar and the evening ones
  /// are the same twenty-four texts, read twice) is stored under a key built
  /// from the session and the id, so the two readings never add up into one
  /// number.
  Stream<Map<String, int>> watchDay(DateTime day);

  Stream<Set<String>> watchFavourites();

  Future<void> incrementDhikr(String dhikrId, DateTime day, {String session});

  /// The storage key of one dhikr in one session, so the screen and the
  /// repository cannot disagree about which counter a tap belongs to.
  static String sessionKey(String dhikrId, String session) =>
      session.isEmpty ? dhikrId : '$session|$dhikrId';

  Future<void> resetDay(DateTime day);

  Future<void> toggleFavourite(String dhikrId);

  Stream<TasbeehState> watchTasbeeh();

  Future<void> setTarget(int target);

  /// Adds one to the counter, closing a session when the target is reached.
  Future<TasbeehState> incrementTasbeeh();

  Future<void> resetTasbeeh();

  Stream<List<TasbeehSession>> watchSessions({int limit = 10});

  /// The adhkar the user added, newest first.
  Stream<List<CustomDhikr>> watchCustomDhikr();

  Future<void> saveCustomDhikr(CustomDhikr dhikr);

  Future<void> deleteCustomDhikr(String id);

  /// The dhikr counters on the tasbeeh, in the order they were added.
  Stream<List<TasbeehCounter>> watchCounters();

  /// Puts a dhikr on the tasbeeh. A dhikr already there is not added twice.
  Future<TasbeehCounter> addCounter({
    String? dhikrId,
    required String body,
    int? target,
  });

  /// Counts one on a counter, and closes it when it reaches its target.
  Future<TasbeehCounter> countOn(String counterId);

  /// Sets the target of a counter; null means no target.
  Future<void> setCounterTarget(String counterId, int? target);

  Future<void> removeCounter(String counterId);
}
