/// A medicine the user takes and when. The app is a reminder tool: it never
/// diagnoses, never suggests a dose and never changes what a doctor prescribed.
class Medication {
  const Medication({
    required this.id,
    required this.name,
    this.dose,
    required this.times,
    required this.startDate,
    this.endDate,
    this.stockCount,
    this.refillAt,
    this.notes,
    this.active = true,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String? dose;

  /// Times of day as 24h 'HH:mm'.
  final List<String> times;
  final DateTime startDate;
  final DateTime? endDate;
  final int? stockCount;
  final int? refillAt;
  final String? notes;
  final bool active;
  final DateTime createdAt;

  /// True when the stock has fallen to the refill point.
  bool get needsRefill {
    final stock = stockCount;
    final threshold = refillAt;
    if (stock == null) return false;
    if (threshold == null) return stock <= 3;
    return stock <= threshold;
  }

  /// Whether the medicine is expected on [day].
  bool scheduledOn(DateTime day) {
    final date = DateTime(day.year, day.month, day.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    if (date.isBefore(start)) return false;
    final end = endDate;
    if (end == null) return true;
    return !date.isAfter(DateTime(end.year, end.month, end.day));
  }
}

/// What was recorded for one dose.
enum DoseStatus { taken, skipped, snoozed }

/// One recorded dose.
class MedicationLog {
  const MedicationLog({
    required this.id,
    required this.medicationId,
    required this.day,
    required this.slot,
    required this.status,
    required this.recordedAt,
  });

  final String id;
  final String medicationId;
  final String day;
  final String slot;
  final DoseStatus status;
  final DateTime recordedAt;
}

/// A medicine with today's doses resolved, for the list.
class MedicationToday {
  const MedicationToday({
    required this.medication,
    required this.taken,
    required this.skipped,
    required this.adherencePercent,
  });

  final Medication medication;
  final Set<String> taken;
  final Set<String> skipped;

  /// Share of the last seven days' scheduled doses that were taken.
  final int adherencePercent;

  bool get due => medication.active && medication.scheduledOn(DateTime.now());
}
