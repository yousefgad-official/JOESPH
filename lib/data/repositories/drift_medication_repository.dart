import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/medication.dart';
import '../../domain/repositories/medication_repository.dart';
import '../db/app_database.dart';

/// Medication schedules and dose logs in the local database.
class DriftMedicationRepository implements MedicationRepository {
  DriftMedicationRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Medication>> watchMedications() {
    final query = _db.select(_db.medications)
      ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]);
    return query.watch().map(
      (rows) => rows
          .map(
            (row) => Medication(
              id: row.id,
              name: row.name,
              dose: row.dose,
              times: row.times.split(',').where((t) => t.isNotEmpty).toList(),
              startDate: row.startDate,
              endDate: row.endDate,
              stockCount: row.stockCount,
              refillAt: row.refillAt,
              notes: row.notes,
              active: row.active,
              createdAt: row.createdAt,
            ),
          )
          .toList(),
    );
  }

  @override
  Stream<List<MedicationLog>> watchLogs() {
    final query = _db.select(_db.medicationLogs);
    return query.watch().map(
      (rows) => rows
          .map(
            (row) => MedicationLog(
              id: row.id,
              medicationId: row.medicationId,
              day: row.day,
              slot: row.slot,
              status: DoseStatus.values.firstWhere(
                (status) => status.name == row.status,
                orElse: () => DoseStatus.taken,
              ),
              recordedAt: row.recordedAt,
            ),
          )
          .toList(),
    );
  }

  @override
  Future<void> saveMedication(Medication medication) {
    return _db.into(_db.medications).insertOnConflictUpdate(
      MedicationsCompanion.insert(
        id: medication.id,
        name: medication.name,
        dose: Value(medication.dose),
        times: medication.times.join(','),
        startDate: medication.startDate,
        endDate: Value(medication.endDate),
        stockCount: Value(medication.stockCount),
        refillAt: Value(medication.refillAt),
        notes: Value(medication.notes),
        active: Value(medication.active),
        createdAt: medication.createdAt,
      ),
    );
  }

  @override
  Future<void> deleteMedication(String id) async {
    await (_db.delete(_db.medicationLogs)
          ..where((t) => t.medicationId.equals(id)))
        .go();
    await (_db.delete(_db.medications)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<void> setActive(String id, bool active) {
    return (_db.update(_db.medications)..where((t) => t.id.equals(id)))
        .write(MedicationsCompanion(active: Value(active)));
  }

  @override
  Future<void> recordDose({
    required String medicationId,
    required String day,
    required String slot,
    required DoseStatus status,
  }) async {
    await clearDose(medicationId, day, slot);
    await _db.into(_db.medicationLogs).insert(
      MedicationLogsCompanion.insert(
        id: const Uuid().v4(),
        medicationId: medicationId,
        day: day,
        slot: slot,
        status: status.name,
        recordedAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> clearDose(String medicationId, String day, String slot) async {
    await (_db.delete(_db.medicationLogs)..where(
          (t) =>
              t.medicationId.equals(medicationId) &
              t.day.equals(day) &
              t.slot.equals(slot),
        ))
        .go();
  }
}
