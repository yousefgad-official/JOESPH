import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/repositories/audit_repository.dart';
import '../db/app_database.dart';

class DriftAuditRepository implements AuditRepository {
  DriftAuditRepository(this._db);

  final AppDatabase _db;

  @override
  Future<void> record(String kind, String detail) async {
    await _db.into(_db.auditEntries).insert(
      AuditEntriesCompanion.insert(
        id: const Uuid().v4(),
        at: DateTime.now(),
        kind: kind,
        detail: detail.length > 200 ? detail.substring(0, 200) : detail,
      ),
    );
  }

  @override
  Stream<List<AuditEntry>> watchRecent({int limit = 100}) {
    final query = _db.select(_db.auditEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.at, mode: OrderingMode.desc),
      ])
      ..limit(limit);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          AuditEntry(
            id: row.id,
            at: row.at,
            kind: row.kind,
            detail: row.detail,
          ),
      ],
    );
  }

  @override
  Future<void> clear() => _db.delete(_db.auditEntries).go();
}
