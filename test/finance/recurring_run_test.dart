import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_finance_extras_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/finance_extras.dart';

void main() {
  late AppDatabase db;
  late DriftFinanceExtrasRepository extras;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    extras = DriftFinanceExtrasRepository(db);
    await DriftAccountRepository(db).save(
      Account(
        id: 'a1',
        name: 'المحفظة',
        type: AccountType.cash,
        openingBalanceMinor: 0,
        currency: 'EGP',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      ),
    );
  });

  tearDown(() async => db.close());

  test('a rule years behind catches up once and stops writing', () async {
    final now = DateTime(2026, 12, 18);
    await extras.saveRecurring(
      RecurringRule(
        id: 'r1',
        type: 'expense',
        amountMinor: 1000,
        currency: 'EGP',
        accountId: 'a1',
        frequency: RecurrenceFrequency.weekly,
        nextRunAt: DateTime(2009, 1, 1),
        createdAt: DateTime(2009, 1, 1),
      ),
    );

    final first = await extras.runDueRecurring(now);
    expect(first, lessThanOrEqualTo(500));

    final rule = (await extras.watchRecurring().first).single;
    expect(
      rule.nextRunAt.isAfter(now),
      isTrue,
      reason:
          'the cap has to leave the rule ahead of now, or the next launch '
          'writes another 500 rows',
    );

    final second = await extras.runDueRecurring(now);
    expect(second, 0);
  });
}
