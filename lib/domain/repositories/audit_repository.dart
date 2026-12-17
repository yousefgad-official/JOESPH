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

  Future<void> clear();
}
