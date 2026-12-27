/// A dhikr the user added themselves.
class CustomDhikr {
  const CustomDhikr({
    required this.id,
    required this.body,
    this.source,
    this.target,
    required this.createdAt,
  });

  final String id;
  final String body;

  /// What the user wrote about its virtue, or where they took it from.
  final String? source;

  /// The count they want to reach, when they set one.
  final int? target;
  final DateTime createdAt;
}

/// One dhikr on the tasbeeh, with its own count and target.
class TasbeehCounter {
  const TasbeehCounter({
    required this.id,
    this.dhikrId,
    required this.body,
    this.target,
    required this.count,
    required this.createdAt,
  });

  final String id;

  /// The dhikr this counter counts, when it came from one.
  final String? dhikrId;
  final String body;
  final int? target;
  final int count;
  final DateTime createdAt;
}
