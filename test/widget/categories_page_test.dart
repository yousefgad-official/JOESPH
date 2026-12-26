import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_transaction_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/category.dart';
import 'package:joesph/domain/models/txn.dart';
import 'package:material_ui/material_ui.dart';

/// The categories screen, driven the way a person reaches it: the finance tab,
/// the tile on it, then the screen.
void main() {
  late AppDatabase db;
  late DriftCategoryRepository categories;
  late DriftTransactionRepository transactions;

  final now = DateTime(2026, 12, 20, 9);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    categories = DriftCategoryRepository(db);
    transactions = DriftTransactionRepository(db);
    await categories.ensureDefaults();
    await DriftAccountRepository(db).save(
      Account(
        id: 'acc-1',
        name: 'المحفظة',
        type: AccountType.cash,
        openingBalanceMinor: 500000,
        currency: 'EGP',
        createdAt: now,
        updatedAt: now,
      ),
    );
  });

  tearDown(() async => db.close());

  Future<void> openCategories(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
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
          todayProvider.overrideWithValue(now),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();

    // The finance section lives behind the tools sheet, like every section
    // that is not one of the five bar destinations.
    await tester.tap(find.byIcon(Icons.grid_view_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('المالية').first);
    await tester.pumpAndSettle();

    final tile = find.text('اكتب تصنيفاتك انت، لكل مصروف ودخل، واختار لها أيقونة ولون.');
    await tester.scrollUntilVisible(
      tile,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    // The scroll stops as soon as the tile is built, which can leave it a few
    // pixels below the fold; bring it fully on screen before tapping.
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
  }

  testWidgets('a new category is written and appears at once', (tester) async {
    await openCategories(tester);

    await tester.tap(find.text('تصنيف جديد'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'قهوة');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(find.text('قهوة'), findsWidgets);
    final saved = await categories.getCategories();
    expect(saved.map((c) => c.name), contains('قهوة'));
  });

  testWidgets('removing a category asks where its money goes first', (
    tester,
  ) async {
    await categories.save(
      Category(
        id: 'cat-coffee',
        name: 'قهوة',
        kind: CategoryKind.expense,
        colorHex: '#2857EC',
        iconKey: 'restaurant',
        createdAt: now,
      ),
    );
    await transactions.save(
      Txn(
        id: 'txn-1',
        type: TxnType.expense,
        amountMinor: 2500,
        currency: 'EGP',
        occurredAt: now,
        accountId: 'acc-1',
        categoryId: 'cat-coffee',
        createdAt: now,
        updatedAt: now,
      ),
    );

    await openCategories(tester);

    final row = find.ancestor(
      of: find.text('قهوة'),
      matching: find.byType(ListTile),
    );
    await tester.tap(
      find.descendant(of: row, matching: find.byIcon(Icons.delete_outline)),
    );
    await tester.pumpAndSettle();

    expect(find.text('فين تروح المعاملات؟'), findsOneWidget);
    expect(find.textContaining('مفيش معاملة هتتحذف'), findsOneWidget);

    await tester.tap(find.text('طعام ومشروبات').last);
    await tester.pumpAndSettle();

    expect(await categories.findById('cat-coffee'), isNull);
    final moved = await transactions.findById('txn-1');
    expect(moved, isNotNull, reason: 'the transaction is never deleted');
    expect(moved?.categoryId, 'cat-food');
  });
}
