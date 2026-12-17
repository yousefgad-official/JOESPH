import '../models/account.dart';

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
