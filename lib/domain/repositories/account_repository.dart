import '../models/account.dart';

/// Thrown when an account cannot be deleted because movements still point at
/// it. Deleting it anyway would either fail on the foreign key or take the
/// user's transactions with it, so the repository refuses and says why.
class AccountInUseException implements Exception {
  const AccountInUseException(this.movementCount);

  final int movementCount;

  @override
  String toString() =>
      'AccountInUseException: $movementCount movements still use this account';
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
