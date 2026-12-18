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
  }) {
    // The log and the box move together: a kill between them would leave a dose
    // marked as taken that never came out of the stock, or the other way round.
    return _db.transaction(() async {
      // What the slot said before decides whether the stock moves: only a change
      // into "taken" takes a dose out of the box, and undoing one puts it back.
      final previous = await (_db.select(_db.medicationLogs)..where(
            (t) =>
                t.medicationId.equals(medicationId) &
                t.day.equals(day) &
                t.slot.equals(slot),
          ))
          .getSingleOrNull();
      final wasTaken = previous?.status == DoseStatus.taken.name;
      final isTaken = status == DoseStatus.taken;

      await _deleteLog(medicationId, day, slot);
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
      if (wasTaken != isTaken) {
        await _moveStock(medicationId, isTaken ? -1 : 1);
      }
    });
  }

  /// Counts the box down (or back up) without ever going below zero.
  Future<void> _moveStock(String medicationId, int by) async {
    final row = await (_db.select(
      _db.medications,
    )..where((t) => t.id.equals(medicationId))).getSingleOrNull();
    final stock = row?.stockCount;
    if (row == null || stock == null) return;
    final next = (stock + by).clamp(0, 1 << 30);
    if (next == stock) return;
    await (_db.update(_db.medications)..where((t) => t.id.equals(medicationId)))
        .write(MedicationsCompanion(stockCount: Value(next)));
  }

  @override
  Future<void> clearDose(String medicationId, String day, String slot) {
    // Clearing a dose that was taken gives the dose back to the box. The stock
    // and the log move together here for the same reason they do in
    // recordDose: a kill between them would lose a dose from the box.
    return _db.transaction(() async {
      final previous = await (_db.select(_db.medicationLogs)..where(
            (t) =>
                t.medicationId.equals(medicationId) &
                t.day.equals(day) &
                t.slot.equals(slot),
          ))
          .getSingleOrNull();
      if (previous?.status == DoseStatus.taken.name) {
        await _moveStock(medicationId, 1);
      }
      await _deleteLog(medicationId, day, slot);
    });
  }

  Future<void> _deleteLog(String medicationId, String day, String slot) {
    return (_db.delete(_db.medicationLogs)..where(
          (t) =>
              t.medicationId.equals(medicationId) &
              t.day.equals(day) &
              t.slot.equals(slot),
        ))
        .go();
  }
}
