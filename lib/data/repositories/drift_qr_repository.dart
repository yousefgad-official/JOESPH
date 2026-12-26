import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/qr_scan.dart';
import '../../domain/repositories/qr_repository.dart';
import '../db/app_database.dart';

class DriftQrRepository implements QrRepository {
  DriftQrRepository(this._db);

  final AppDatabase _db;

  QrScan _toModel(QrScanRow row) => QrScan(
    id: row.id,
    payload: row.payload,
    format: row.format,
    scannedAt: row.scannedAt,
  );

  @override
  Stream<List<QrScan>> watch() {
    final query = _db.select(_db.qrScans)
      ..orderBy([(t) => OrderingTerm.desc(t.scannedAt)])
      ..limit(200);
    return query.watch().map((rows) => rows.map(_toModel).toList());
  }

  @override
  Future<QrScan> record(String payload, {String format = 'qr'}) async {
    final trimmed = payload.trim();
    final existing =
        await (_db.select(_db.qrScans)
              ..where((t) => t.payload.equals(trimmed)))
            .getSingleOrNull();
    final now = DateTime.now();
    if (existing != null) {
      await (_db.update(_db.qrScans)..where((t) => t.id.equals(existing.id)))
          .write(QrScansCompanion(scannedAt: Value(now)));
      return QrScan(
        id: existing.id,
        payload: trimmed,
        format: existing.format,
        scannedAt: now,
      );
    }
    final id = const Uuid().v4();
    await _db
        .into(_db.qrScans)
        .insert(
          QrScansCompanion.insert(
            id: id,
            payload: trimmed,
            format: Value(format),
            scannedAt: now,
          ),
        );
    return QrScan(id: id, payload: trimmed, format: format, scannedAt: now);
  }

  @override
  Future<void> remove(String id) async {
    await (_db.delete(_db.qrScans)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<void> clear() async {
    await _db.delete(_db.qrScans).go();
  }
}
