import '../models/account.dart';

/// Thrown when an account cannot be deleted because something still points at
/// it. Deleting it anyway would either fail on the foreign key or take the
/// user's records with it, so the repository refuses and says what is in the
/// way: movements, recurring rules, or both.
class AccountInUseException implements Exception {
  const AccountInUseException(
    this.movementCount, {
    this.recurringRuleCount = 0,
  });

  final int movementCount;

  /// Rules that would post into this account. A rule is not a movement yet, so
  /// counting movements alone let the delete through and the foreign key threw
  /// a raw database error at the user.
  final int recurringRuleCount;

  bool get hasMovements => movementCount > 0;
  bool get hasRecurringRules => recurringRuleCount > 0;

  @override
  String toString() =>
      'AccountInUseException: $movementCount movements and '
      '$recurringRuleCount recurring rules still use this account';
}

/// Storage contract for accounts.
///
/// The UI and the domain never see drift. A future sync engine can add a
/// second implementation without touching anything above this interface.
abstract class AccountRepository {
  Stream<List<Account>> watchAccounts({bool includeArchived = false});

  /// Accounts with their computed balance, newest activity first.
  Stream<List<AccountBalance>> watchBalances({bool includeArchived = false});

  Future<List<Account>> getAccounts({bool includeArchived = false});

  Future<Account?> findById(String id);

  Future<void> save(Account account);

  Future<void> setArchived(String id, {required bool archived});

  Future<void> delete(String id);
}
