// A measurement tool, not a test: prints the shrink factor and the painted
// size of the two money cards at four text sizes, on a 393-wide screen.
// Run with:  flutter test test/shots/stat_scale_probe.dart
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_budget_repository.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_task_repository.dart';
import 'package:joesph/data/repositories/drift_transaction_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:joesph/domain/models/budget.dart';
import 'package:joesph/domain/models/task_item.dart';
import 'package:joesph/domain/models/txn.dart';
import 'package:material_ui/material_ui.dart';

const _width = 393.0;

class _Section extends AppSectionNotifier {
  _Section(this.section);
  final AppSection section;
  @override
  AppSection build() => section;
}

void main() {
  late AppDatabase db;
  final now = DateTime(2026, 12, 19, 9);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftAccountRepository(db).save(
      Account(
        id: 'acc-bank',
        name: 'البنك الأهلي المصري',
        type: AccountType.bank,
        openingBalanceMinor: 420000,
        currency: 'EGP',
        createdAt: now,
        updatedAt: now,
      ),
    );
    final cats = await DriftCategoryRepository(db).getCategories();
    final expense = cats.where((c) => c.kind.name == 'expense').toList();
    await DriftTransactionRepository(db).save(
      Txn(
        id: 't1',
        type: TxnType.expense,
        amountMinor: 836500,
        currency: 'EGP',
        occurredAt: DateTime(2026, 12, 3, 12),
        accountId: 'acc-bank',
        categoryId: expense.isNotEmpty ? expense.first.id : null,
        payee: 'سوبر ماركت',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await DriftTaskRepository(db).save(
      TaskItem(
        id: 'k1',
        title: 'مراجعة تقرير المشروع',
        priority: TaskPriority.high,
        status: TaskStatus.open,
        dueAt: DateTime(2026, 12, 19, 11),
        createdAt: now,
        updatedAt: now,
      ),
    );
    await DriftBudgetRepository(db).save(
      Budget(
        id: 'b1',
        periodKey: '2026-12',
        limitMinor: 900000,
        currency: 'EGP',
        createdAt: now,
        updatedAt: now,
      ),
    );
  });
  tearDown(() async => db.close());

  for (final scale in [1.0, 1.3, 1.49, 1.5, 1.51, 1.8, 2.0]) {
    testWidgets('money cards at $scale', (tester) async {
      tester.view.physicalSize = const Size(_width * 3, 900 * 3);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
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
            settingsProvider.overrideWith(
              (ref) => Stream.value(
                const AppSettings(
                  languageCode: 'ar',
                  themeMode: ThemeMode.light,
                ),
              ),
            ),
            appSectionProvider.overrideWith(() => _Section(AppSection.home)),
          ],
          child: const JoesphApp(),
        ),
      );
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
      // ignore: avoid_print
      print('=== text size $scale ===');
      for (final element in tester.allElements) {
        final widget = element.widget;
        if (widget is! Text) continue;
        final value = widget.data ?? widget.textSpan?.toPlainText();
        if (value == null || !value.contains('ج.م')) continue;
        final box = element.renderObject;
        if (box is! RenderBox || !box.hasSize) continue;
        final tl = box.localToGlobal(Offset.zero);
        final br = box.localToGlobal(box.size.bottomRight(Offset.zero));
        final painted = br.dx - tl.dx;
        final layout = box.size.width;
        final shrink = layout == 0 ? 1.0 : painted / layout;
        // ignore: avoid_print
        print('  "$value" layout=${layout.toStringAsFixed(1)} '
            'painted=${painted.toStringAsFixed(1)} '
            'shrink=${shrink.toStringAsFixed(3)} '
            'effective=${(scale * shrink).toStringAsFixed(3)}x '
            'lines=${box.size.height.toStringAsFixed(1)}');
      }
    });
  }
}
