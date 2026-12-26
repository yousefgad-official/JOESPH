import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/repositories/audit_repository.dart';
import '../db/app_database.dart';

class DriftAuditRepository implements AuditRepository {
  DriftAuditRepository(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;

  /// Where the entry's timestamp comes from. The app reads the wall clock; a
  /// test pins it, because an audit row is drawn on the settings screen and a
  /// golden that carries the minute it was generated can never pass twice.
  final DateTime Function() _now;

  @override
  Future<void> record(String kind, String detail) async {
    await _db.into(_db.auditEntries).insert(
      AuditEntriesCompanion.insert(
        id: const Uuid().v4(),
        at: _now(),
        kind: kind,
        detail: detail.length > 200 ? detail.substring(0, 200) : detail,
      ),
    );
  }

  @override
  Stream<List<AuditEntry>> watchRecent({int limit = 100}) {
    // Timestamps only carry seconds here, so two changes in the same second
    // are ordered by rowid: the later insert is the newer change.
    return _db
        .customSelect(
          'SELECT id, at, kind, detail FROM audit_entries '
          'ORDER BY at DESC, rowid DESC LIMIT ?',
          variables: [Variable.withInt(limit)],
          readsFrom: {_db.auditEntries},
        )
        .watch()
        .map(
          (rows) => [
            for (final row in rows)
              AuditEntry(
                id: row.read<String>('id'),
                at: row.read<DateTime>('at'),
                kind: row.read<String>('kind'),
                detail: row.read<String>('detail'),
              ),
          ],
        );
  }

  @override
  Future<int> count() async {
    final row = await _db
        .customSelect('SELECT COUNT(*) AS n FROM audit_entries')
        .getSingle();
    return row.read<int>('n');
  }

  @override
  Future<void> clear() => _db.delete(_db.auditEntries).go();
}
