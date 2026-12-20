// A capture tool, not a test: renders the tasks, finance and home screens at a
// 393-wide screen with the system text size at 1.8, the setting the filter row
// broke at. The images are the evidence for the fix; the gate is
// test/a11y/text_scale_test.dart.
//
// Run with:  flutter test --update-goldens test/shots/text_scale_shot.dart
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_budget_repository.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_event_repository.dart';
import 'package:joesph/data/repositories/drift_habit_repository.dart';
import 'package:joesph/data/repositories/drift_task_repository.dart';
import 'package:joesph/data/repositories/drift_transaction_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:joesph/domain/models/budget.dart';
import 'package:joesph/domain/models/calendar_event.dart';
import 'package:joesph/domain/models/habit.dart';
import 'package:joesph/domain/models/task_item.dart';
import 'package:joesph/domain/models/txn.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

class _Section extends AppSectionNotifier {
  _Section(this.section);
  final AppSection section;
  @override
  AppSection build() => section;
}

Future<void> _seed(AppDatabase db, DateTime now) async {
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
  await DriftEventRepository(db).save(
    CalendarEvent(
      id: 'e1',
      title: 'اجتماع الفريق',
      startsAt: DateTime(2026, 12, 19, 10),
      endsAt: DateTime(2026, 12, 19, 11),
      createdAt: now,
      updatedAt: now,
    ),
  );
  await DriftHabitRepository(db).saveHabit(
    Habit(id: 'h1', name: 'قراءة', schedule: '1111111', createdAt: now),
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
}

void main() {
  late AppDatabase db;
  final now = DateTime(2026, 12, 19, 9);

  setUpAll(() async {
    await _loadFont('Tajawal', [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Medium.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
      'assets/fonts/Tajawal-ExtraBold.ttf',
    ]);
    await _loadFont('Montserrat', [
      'assets/fonts/Montserrat-Regular.ttf',
      'assets/fonts/Montserrat-Medium.ttf',
      'assets/fonts/Montserrat-SemiBold.ttf',
      'assets/fonts/Montserrat-Bold.ttf',
    ]);
    final iconFont = File(
      '${Platform.environment['FLUTTER_ROOT'] ?? '/home/sandbox/sdk/flutter'}'
      '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (iconFont.existsSync()) {
      await _loadFont('MaterialIcons', [iconFont.path]);
    }
  });

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await _seed(db, now);
  });
  tearDown(() async => db.close());

  Future<void> shoot(
    WidgetTester tester,
    AppSection section,
    String name,
    double scale,
  ) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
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
              const AppSettings(languageCode: 'ar', themeMode: ThemeMode.light),
            ),
          ),
          appSectionProvider.overrideWith(() => _Section(section)),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('tasks at 1.8', (t) async {
    await shoot(t, AppSection.tasks, 'scale-tasks-180', 1.8);
  });
  testWidgets('finance at 1.8', (t) async {
    await shoot(t, AppSection.finance, 'scale-finance-180', 1.8);
  });
  testWidgets('tasks at 1.0', (t) async {
    await shoot(t, AppSection.tasks, 'scale-tasks-100', 1.0);
  });
  for (final (scale, label) in const [
    (1.3, '130'),
    (1.5, '150'),
    (1.8, '180'),
    (2.0, '200'),
  ]) {
    testWidgets('home at $scale', (t) async {
      await shoot(t, AppSection.home, 'scale-home-$label', scale);
    });
  }
}
