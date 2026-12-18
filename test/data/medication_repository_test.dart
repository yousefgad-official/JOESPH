import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_medication_repository.dart';
import 'package:joesph/domain/models/medication.dart';

void main() {
  late AppDatabase db;
  late DriftMedicationRepository medications;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    medications = DriftMedicationRepository(db);
  });

  tearDown(() async => db.close());

  Medication medicine({int? stock}) => Medication(
    id: 'm1',
    name: 'أموكسيسيلين',
    dose: 'قرص',
    times: const ['08:00', '20:00'],
    startDate: DateTime(2026, 12, 1),
    stockCount: stock,
    refillAt: 3,
    createdAt: DateTime(2026, 12, 1),
  );

  test('a medicine keeps its times in order', () async {
    await medications.saveMedication(medicine());
    final all = await medications.watchMedications().first;
    expect(all.single.times, ['08:00', '20:00']);
    expect(all.single.dose, 'قرص');
  });

  test('taking a dose counts the box down and undoing puts it back', () async {
    await medications.saveMedication(medicine(stock: 10));

    await medications.recordDose(
      medicationId: 'm1',
      day: '2026-12-17',
      slot: '08:00',
      status: DoseStatus.taken,
    );
    expect(
      (await medications.watchMedications().first).single.stockCount,
      9,
      reason: 'a dose that was taken comes out of the box',
    );

    // Changing the answer to "skipped" puts it back: it was never swallowed.
    await medications.recordDose(
      medicationId: 'm1',
      day: '2026-12-17',
      slot: '08:00',
      status: DoseStatus.skipped,
    );
    expect((await medications.watchMedications().first).single.stockCount, 10);

    await medications.recordDose(
      medicationId: 'm1',
      day: '2026-12-17',
      slot: '08:00',
      status: DoseStatus.taken,
    );
    expect((await medications.watchMedications().first).single.stockCount, 9);

    await medications.clearDose('m1', '2026-12-17', '08:00');
    expect(
      (await medications.watchMedications().first).single.stockCount,
      10,
      reason: 'clearing the answer undoes the dose, so it is not lost',
    );
  });

  test('a dose can be taken, changed to skipped and cleared', () async {
    await medications.saveMedication(medicine());
    await medications.recordDose(
      medicationId: 'm1',
      day: '2026-12-17',
      slot: '08:00',
      status: DoseStatus.taken,
    );
    expect((await medications.watchLogs().first).single.status, DoseStatus.taken);

    // The same slot is replaced rather than duplicated.
    await medications.recordDose(
      medicationId: 'm1',
      day: '2026-12-17',
      slot: '08:00',
      status: DoseStatus.skipped,
    );
    final logs = await medications.watchLogs().first;
    expect(logs.length, 1);
    expect(logs.single.status, DoseStatus.skipped);

    await medications.clearDose('m1', '2026-12-17', '08:00');
    expect(await medications.watchLogs().first, isEmpty);
  });

  test('the schedule decides the days a medicine is expected', () {
    final course = Medication(
      id: 'm2',
      name: 'دواء',
      times: const ['09:00'],
      startDate: DateTime(2026, 12, 10),
      endDate: DateTime(2026, 12, 20),
      createdAt: DateTime(2026, 12, 10),
    );
    expect(course.scheduledOn(DateTime(2026, 12, 9)), isFalse);
    expect(course.scheduledOn(DateTime(2026, 12, 15)), isTrue);
    expect(course.scheduledOn(DateTime(2026, 12, 21)), isFalse);
  });

  test('a low stock is flagged for refill', () {
    expect(medicine(stock: 2).needsRefill, isTrue);
    expect(medicine(stock: 20).needsRefill, isFalse);
  });

  test('deleting a medicine removes its dose logs', () async {
    await medications.saveMedication(medicine());
    await medications.recordDose(
      medicationId: 'm1',
      day: '2026-12-17',
      slot: '08:00',
      status: DoseStatus.taken,
    );
    await medications.deleteMedication('m1');
    expect(await medications.watchMedications().first, isEmpty);
    expect(await medications.watchLogs().first, isEmpty);
  });
}
