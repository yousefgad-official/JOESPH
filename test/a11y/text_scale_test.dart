// The text-size gate.
//
// WHAT IT HOLDS: at 393 logical pixels wide, with the system text size turned
// up, nothing the user has to read or press may leave the screen, and no row
// may overflow. Measured on the painted rect - a FittedBox gives its child its
// natural size and scales it afterwards, so the child's own size says nothing
// about what the eye sees; localToGlobal carries the transforms.
//
// The measurement that started this: at 1.8 the tasks filter chips «متأخرة»
// and «خلصت» sat at x = -149 and -285, off the left edge in an RTL row that
// scrolls horizontally, so the two filters could not be seen or tapped.
//
// The three screens here are the ones with the most text per row. The check is
// per screen and not per string so a new long string cannot slip in.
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
import 'package:joesph/data/repositories/drift_event_repository.dart';
import 'package:joesph/data/repositories/drift_habit_repository.dart';
import 'package:joesph/data/repositories/drift_task_repository.dart';
import 'package:joesph/data/repositories/drift_transaction_repository.dart';
import 'package:joesph/design/app_chip.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:joesph/domain/models/budget.dart';
import 'package:joesph/domain/models/calendar_event.dart';
import 'package:joesph/domain/models/habit.dart';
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

/// Records with long Arabic amounts, so the widest strings are on screen.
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
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  final now = DateTime(2026, 12, 19, 9);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await _seed(db, now);
  });
  tearDown(() async => db.close());

  Future<void> pumpAt(
    WidgetTester tester,
    AppSection section,
    double scale,
  ) async {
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
              const AppSettings(languageCode: 'ar', themeMode: ThemeMode.light),
            ),
          ),
          appSectionProvider.overrideWith(() => _Section(section)),
        ],
        child: const JoesphApp(),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
  }

  /// Every painted string that leaves the screen, with where it landed.
  List<String> offscreen(WidgetTester tester) {
    final out = <String>[];
    for (final element in tester.allElements) {
      final widget = element.widget;
      if (widget is! Text) continue;
      final value = widget.data ?? widget.textSpan?.toPlainText();
      if (value == null || value.trim().isEmpty) continue;
      final box = element.renderObject;
      if (box is! RenderBox || !box.hasSize) continue;
      final tl = box.localToGlobal(Offset.zero);
      final br = box.localToGlobal(box.size.bottomRight(Offset.zero));
      // Zero painted width is text clipped away on purpose (a hidden label);
      // it is not a string the user can miss.
      if ((br.dx - tl.dx).abs() < 0.5) continue;
      if (tl.dx < -0.5 || br.dx > _width + 0.5) {
        out.add(
          '"${value.replaceAll('\n', ' ')}" at x=${tl.dx.toStringAsFixed(1)} '
          'right=${br.dx.toStringAsFixed(1)}',
        );
      }
    }
    return out;
  }

  for (final (section, name) in const [
    (AppSection.tasks, 'tasks'),
    (AppSection.finance, 'finance'),
    (AppSection.home, 'home'),
  ]) {
    testWidgets('nothing leaves the screen on $name at text size 1.8', (
      tester,
    ) async {
      await pumpAt(tester, section, 1.8);
      expect(offscreen(tester), isEmpty);
    });
  }

  testWidgets('all four task filters are on screen at text size 1.8', (
    tester,
  ) async {
    await pumpAt(tester, AppSection.tasks, 1.8);
    final chips = find.byType(AppChip);
    expect(chips, findsNWidgets(4));
    for (var i = 0; i < 4; i++) {
      final rect = tester.getRect(chips.at(i));
      expect(
        rect.left >= -0.5 && rect.right <= _width + 0.5,
        isTrue,
        reason:
            'task filter ${i + 1} sits at x=${rect.left.toStringAsFixed(1)} '
            'to ${rect.right.toStringAsFixed(1)} on a $_width-wide screen',
      );
    }
  });

  for (final scale in [1.3, 1.5, 2.0]) {
    testWidgets('no row overflows at text size $scale', (tester) async {
      for (final section in [AppSection.home, AppSection.tasks, AppSection.finance]) {
        await pumpAt(tester, section, scale);
        expect(
          tester.takeException(),
          isNull,
          reason: 'a row overflowed on ${section.name} at text size $scale',
        );
      }
    });
  }
}
