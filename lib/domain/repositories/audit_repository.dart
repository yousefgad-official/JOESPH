/// One recorded change.
class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.at,
    required this.kind,
    required this.detail,
  });

  final String id;
  final DateTime at;
  final String kind;
  final String detail;
}

/// The audit log: a plain record of changes, shown to the user.
abstract class AuditRepository {
  Future<void> record(String kind, String detail);

  Stream<List<AuditEntry>> watchRecent({int limit = 100});

  /// How many entries the log holds, all of them: the confirm that guards
  /// clearing it says the number, and [watchRecent] stops at its limit.
  Future<int> count();

  Future<void> clear();
}
