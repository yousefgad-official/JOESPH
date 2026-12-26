/// The kind of account a balance lives in.
enum AccountType { cash, bank, wallet, savings, credit }

class Account {
  const Account({
    required this.id,
    required this.name,
    required this.type,
    required this.openingBalanceMinor,
    required this.currency,
    this.archived = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final AccountType type;
  final int openingBalanceMinor;
  final String currency;
  final bool archived;
  final DateTime createdAt;
  final DateTime updatedAt;

  Account copyWith({
    String? name,
    AccountType? type,
    int? openingBalanceMinor,
    String? currency,
    bool? archived,
    DateTime? updatedAt,
  }) {
    return Account(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      openingBalanceMinor: openingBalanceMinor ?? this.openingBalanceMinor,
      currency: currency ?? this.currency,
      archived: archived ?? this.archived,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// An account together with its computed balance.
class AccountBalance {
  const AccountBalance({required this.account, required this.balanceMinor});

  final Account account;
  final int balanceMinor;
}
