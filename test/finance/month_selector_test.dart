// The finance screen could only ever show this month: every figure followed
// todayProvider. The month strip above the balance moves the whole screen,
// and this test reads the movement off the screen rather than the provider.
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/l10n/keys.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_transaction_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/txn.dart';
import 'package:material_ui/material_ui.dart';

class _Section extends AppSectionNotifier {
  _Section(this.section);
  final AppSection section;

  @override
  AppSection build() => section;
}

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

  testWidgets('shifting the month moves the figures the screen shows', (
    tester,
  ) async {
    await DriftAccountRepository(db).save(
      Account(
        id: 'acc-1',
        name: 'المحفظة',
        type: AccountType.cash,
        openingBalanceMinor: 0,
        currency: 'EGP',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      ),
    );
    final txns = DriftTransactionRepository(db);
    for (final row in [
      (id: 'txn-nov', at: DateTime(2026, 11, 5, 12), minor: 300000),
      (id: 'txn-dec', at: DateTime(2026, 12, 5, 12), minor: 200000),
    ]) {
      await txns.save(
        Txn(
          id: row.id,
          accountId: 'acc-1',
          categoryId: 'cat-food',
          type: TxnType.expense,
          amountMinor: row.minor,
          currency: 'EGP',
          occurredAt: row.at,
          createdAt: row.at,
          updatedAt: row.at,
        ),
      );
    }

    tester.view.physicalSize = const Size(1179, 2556);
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
          todayProvider.overrideWithValue(DateTime(2026, 12, 19, 9, 41)),
          appSectionProvider.overrideWith(() => _Section(AppSection.finance)),
        ],
        child: const JoesphApp(),
      ),
    );
    await settle(tester);

    final strings = tester.element(find.byType(Scaffold).first).strings;
    expect(strings.t(L.pastMonth), isNotEmpty);

    // This month: December's 2,000, and no "past month" marker.
    expect(find.text('ديسمبر 2026'), findsWidgets);
    expect(find.textContaining('2,000.00'), findsWidgets);
    expect(find.text(strings.t(L.pastMonth)), findsNothing);

    // One month back: November's 3,000, and the screen says it is a past month.
    // Tapped by where it sits, not by which icon constant it uses: in Arabic
    // the month goes back from the right-hand button, and the assertion is
    // that the right-hand button is the one that goes back.
    final arrows = find.byWidgetPredicate(
      (w) =>
          w is Icon &&
          (w.icon == Icons.chevron_left || w.icon == Icons.chevron_right),
    );
    expect(arrows, findsNWidgets(2));
    final rects = [
      for (final e in arrows.evaluate())
        tester.getRect(find.byWidget(e.widget)),
    ];
    rects.sort((a, b) => a.left.compareTo(b.left));
    await tester.tapAt(rects.last.center);
    await settle(tester);
    expect(find.text('نوفمبر 2026'), findsWidgets);
    expect(find.textContaining('3,000.00'), findsWidgets);
    expect(find.text(strings.t(L.pastMonth)), findsOneWidget);

    // And back home in one press.
    await tester.tap(find.text(strings.t(L.thisMonth)).first);
    await settle(tester);
    expect(find.text('ديسمبر 2026'), findsWidgets);
    expect(find.text(strings.t(L.pastMonth)), findsNothing);
  });
}
