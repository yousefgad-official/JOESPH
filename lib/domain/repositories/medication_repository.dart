import '../models/medication.dart';

/// Medication schedules and the doses recorded against them.
abstract class MedicationRepository {
  Stream<List<Medication>> watchMedications();

  Stream<List<MedicationLog>> watchLogs();

  Future<void> saveMedication(Medication medication);

  Future<void> deleteMedication(String id);

  Future<void> setActive(String id, bool active);

  /// Records a dose. Re-recording the same slot replaces the earlier answer.
  Future<void> recordDose({
    required String medicationId,
    required String day,
    required String slot,
    required DoseStatus status,
  });

  /// Clears an answer so the dose shows as still open.
  Future<void> clearDose(String medicationId, String day, String slot);
}
