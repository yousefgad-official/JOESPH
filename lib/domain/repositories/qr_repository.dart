import '../models/qr_scan.dart';

/// The local QR history.
abstract class QrRepository {
  Stream<List<QrScan>> watch();

  /// Stores a payload. The same payload read twice updates the timestamp rather
  /// than adding a duplicate row.
  Future<QrScan> record(String payload, {String format = 'qr'});

  Future<void> remove(String id);

  Future<void> clear();
}
