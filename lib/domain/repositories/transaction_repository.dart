import '../models/finance_extras.dart';
import '../models/txn.dart';
import '../models/txn_attachment.dart';

abstract class TransactionRepository {
  Stream<List<Txn>> watchRecent({int limit = 20});

  /// Every transaction inside the calendar month of [month].
  Stream<List<Txn>> watchMonth(DateTime month);

  /// Income and expense totals per month for the trend chart. Transfers are
  /// never included.
  Stream<List<MonthlyTotals>> watchTrend({
    required DateTime endMonth,
    int months = 6,
  });

  /// Expense totals per category for the month of [month].

  Future<List<Txn>> listBetween(DateTime from, DateTime to);

  Future<Txn?> findById(String id);

  Future<void> save(Txn txn);

  /// Saves the transaction and its split lines together, in one database
  /// transaction: a failure cannot leave a transaction whose lines do not
  /// match it. Passing no splits clears the lines it had.
  Future<void> saveWithSplits(Txn txn, List<TxnSplit> splits);

  Future<void> delete(String id);

  Future<void> deleteAll();

  /// The files hung on one transaction, oldest first.
  Stream<List<TxnAttachment>> watchAttachments(String txnId);

  Future<void> addAttachment(TxnAttachment attachment);

  /// Drops the row. The caller deletes the file: the repository does not own
  /// the filesystem.
  Future<void> removeAttachment(String id);
}

/// Thrown when a movement cannot be stored as it stands. A transfer with no
/// destination, or one that points at its own source, takes money out of an
/// account and puts it nowhere: the balance total drops by the amount and
/// nothing on screen explains why. The editor refuses it; so does this.
class InvalidTransferException implements Exception {
  const InvalidTransferException(this.reason);

  final String reason;

  @override
  String toString() => 'InvalidTransferException: $reason';

}
