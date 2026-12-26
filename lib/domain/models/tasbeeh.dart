/// The state of the tasbeeh counter.
class TasbeehState {
  const TasbeehState({
    required this.target,
    required this.count,
    required this.lifetime,
  });

  const TasbeehState.initial() : target = 33, count = 0, lifetime = 0;

  final int target;
  final int count;

  /// Every count ever completed, kept so the user can see their total.
  final int lifetime;

  bool get isComplete => count >= target;
  double get progress => target <= 0 ? 0 : (count / target).clamp(0, 1);
}

/// One finished round of the counter.
class TasbeehSession {
  const TasbeehSession({
    required this.id,
    required this.target,
    required this.count,
    required this.finishedAt,
  });

  final String id;
  final int target;
  final int count;
  final DateTime finishedAt;
}
