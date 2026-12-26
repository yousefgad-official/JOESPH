import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_finance_extras_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/finance_extras.dart';

void main() {
  RecurringRule monthly(DateTime first, {int? dueDay}) => RecurringRule(
    id: 'r1',
    type: 'expense',
    amountMinor: 50000,
    currency: 'EGP',
    accountId: 'a1',
    frequency: RecurrenceFrequency.monthly,
    nextRunAt: first,
    dueDay: dueDay,
    createdAt: DateTime(2027, 1, 1),
  );

  test('a rule on the 31st comes back to the 31st after a short month', () {
    final rule = monthly(DateTime(2027, 1, 31), dueDay: 31);

    final february = rule.nextAfter(DateTime(2027, 1, 31));
    expect(february, DateTime(2027, 2, 28), reason: 'February has no 31st');

    final march = rule.nextAfter(february);
    expect(
      march,
      DateTime(2027, 3, 31),
      reason:
          'the rule keeps the day the user picked; taking it from the clamped '
          'February date slides the rule to the 28th for good',
    );

    final april = rule.nextAfter(march);
    expect(april, DateTime(2027, 4, 30));
    expect(rule.nextAfter(april), DateTime(2027, 5, 31));
  });

  test('the day the user picked survives a save and a read', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final accounts = DriftAccountRepository(db);
    final extras = DriftFinanceExtrasRepository(db);

    await accounts.save(
      Account(
        id: 'a1',
        name: 'المحفظة',
        type: AccountType.cash,
        openingBalanceMinor: 0,
        currency: 'EGP',
        createdAt: DateTime(2027, 1, 1),
        updatedAt: DateTime(2027, 1, 1),
      ),
    );
    await extras.saveRecurring(monthly(DateTime(2027, 1, 31), dueDay: 31));

    final saved = (await extras.watchRecurring().first).single;
    expect(
      saved.dueDay,
      31,
      reason: 'a lost due day puts the rule back on the sliding path',
    );
  });
}
