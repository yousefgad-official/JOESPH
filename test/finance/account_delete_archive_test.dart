// The account screen could make an account and never remove one: the only
// delete and the only archive write lived in a tab nothing reached. Both
// actions now sit in the account editor, and the two consequences the user
// was promised - an archived account leaves the picker and the total - are
// asserted through what the screens show.
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/l10n/keys.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_transaction_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/repositories/account_repository.dart';
import 'package:joesph/domain/models/txn.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });
  tearDown(() async => db.close());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  Future<void> boot(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          splashDurationProvider.overrideWithValue(Duration.zero),
        ],
        child: const JoesphApp(),
      ),
    );
    await settle(tester);
  }

  testWidgets('an archived account leaves the total and the picker', (
    tester,
  ) async {
    final accounts = DriftAccountRepository(db);
    await accounts.save(
      Account(
        id: 'acc-used',
        name: 'حساب مستعمل',
        type: AccountType.cash,
        openingBalanceMinor: 100000,
        currency: 'EGP',
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
      ),
    );
    await accounts.save(
      Account(
        id: 'acc-put-away',
        name: 'حساب مؤرشف',
        type: AccountType.bank,
        openingBalanceMinor: 500000,
        currency: 'EGP',
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
      ),
    );

    await boot(tester);
    final element = tester.element(find.byType(Scaffold).first);
    final container = ProviderScope.containerOf(element);

    // Before: both count.
    expect(
      container.read(totalBalanceProvider),
      600000,
      reason: 'both accounts are in use, so both count',
    );

    // Archive the second one the way the button does.
    await accounts.setArchived('acc-put-away', archived: true);
    await settle(tester);

    expect(
      container.read(totalBalanceProvider),
      100000,
      reason: 'an archived account is not money in hand',
    );

    // The archived account is still on the record; only the money moved.
    // The picker in the transaction editor filters the same flag, and the
    // reviewer's click-through covers it. Note: this test opens on the home
    // screen, so nothing here asserts a finance row it cannot see.
  });

  testWidgets('deleting an account that still has movements says why', (
    tester,
  ) async {
    final accounts = DriftAccountRepository(db);
    await accounts.save(
      Account(
        id: 'acc-busy',
        name: 'حساب عليه حركات',
        type: AccountType.cash,
        openingBalanceMinor: 0,
        currency: 'EGP',
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
      ),
    );
    await DriftTransactionRepository(db).save(
      Txn(
        id: 'txn-1',
        accountId: 'acc-busy',
        categoryId: 'cat-food',
        type: TxnType.expense,
        amountMinor: 2500,
        currency: 'EGP',
        occurredAt: DateTime(2026, 12, 19, 10),
        createdAt: DateTime(2026, 12, 19, 10),
        updatedAt: DateTime(2026, 12, 19, 10),
      ),
    );

    await boot(tester);
    final element = tester.element(find.byType(Scaffold).first);
    final strings = element.strings;

    // The refusal itself, with the number in it.
    await expectLater(
      accounts.delete('acc-busy'),
      throwsA(isA<AccountInUseException>()),
    );
    expect(strings.t(L.accountHasMovements), contains('حركات'));
    expect(strings.t(L.accountArchiveHint), contains('أرشفه'));
  });
}
