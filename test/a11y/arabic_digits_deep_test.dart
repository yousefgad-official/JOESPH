// The Arabic digit gate, one layer deeper.
//
// test/a11y/arabic_digits_test.dart renders the fourteen sections and reads
// every string. That covers the first screen of each section. It does not
// reach the screens and panels underneath them, and those are where the
// numbers live: a board with a count per column, a habit grid with a four-week
// tally, a medication list with doses and days.
//
// This file opens those surfaces directly, with real records, and reads the
// same way: any Latin digit in the tree fails unless the surface and the string
// are named below. Every exception here is a decision, not an oversight.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/l10n/keys.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_finance_extras_repository.dart';
import 'package:joesph/data/repositories/drift_habit_repository.dart';
import 'package:joesph/data/repositories/drift_medication_repository.dart';
import 'package:joesph/data/repositories/drift_task_repository.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:joesph/domain/models/habit.dart';
import 'package:joesph/domain/models/task_item.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/finance_extras.dart';
import 'package:joesph/domain/models/medication.dart';
import 'package:joesph/domain/models/budget.dart';
import 'package:joesph/domain/models/txn.dart';
import 'package:joesph/features/finance/extras_tabs.dart';
import 'package:joesph/features/finance/widgets/budget_progress_card.dart';
import 'package:joesph/features/finance/widgets/category_pie_chart.dart';
import 'package:joesph/features/health/medication_page.dart';
import 'package:joesph/features/settings/backup_section.dart';
import 'package:joesph/features/settings/settings_page.dart';
import 'package:joesph/features/finance/widgets/split_editor.dart';
import 'package:joesph/domain/models/category.dart';
import 'package:joesph/design/app_card.dart';
import 'package:joesph/features/tasks/habits_tab.dart';
import 'package:joesph/features/tasks/task_board_page.dart';
import 'package:material_ui/material_ui.dart';

/// A Latin digit anywhere in a rendered string.
final _digit = RegExp(r'[0-9]');

/// Strings that may keep a Latin digit, per surface, with the reason.
const _allowed = <String, List<String>>{
  'the medication screen': [
    // The dose times are the user's own data, stored as HH:MM and drawn as
    // stored: «08:00 | 20:00». Whether they should read in Arabic-Indic digits
    // like the prayer times do is a product decision, not a defect to settle
    // here, so it is named instead of hidden. Reported and waiting.
    '08:00',
    '20:00',
  ],
  'the About card': [
    // The version is an identifier, not a number to read: it has to match
    // pubspec.yaml and the artifact that was built from it, and
    // test/brand/version_test.dart keeps Brand equal to pubspec for that
    // reason. Arabic-Indic digits here would print a version that does not
    // exist anywhere else.
    '0.2.1 (3)',
    // One LTR legal notice: the year sits inside a line that has to name the
    // brand in Latin, which the brand rules fix. Turning only the year would
    // leave the notice in two numeral systems in one line.
    '© 2026 JOESPH — كل الحقوق محفوظة',
  ],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  final now = DateTime(2026, 12, 19, 9);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
    final tasks = DriftTaskRepository(db);
    await tasks.save(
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
    await tasks.save(
      TaskItem(
        id: 'k2',
        title: 'دفع فاتورة الكهرباء',
        priority: TaskPriority.low,
        status: TaskStatus.done,
        dueAt: DateTime(2026, 12, 19, 9),
        completedAt: now,
        createdAt: now,
        updatedAt: now,
      ),
    );
    final habits = DriftHabitRepository(db);
    await habits.saveHabit(
      Habit(id: 'h1', name: 'قراءة', schedule: '1111111', createdAt: now),
    );
    // A tick on the last few days, so the four-week tally is a real number and
    // not a zero that would read the same in any script.
    for (var i = 0; i < 4; i++) {
      final day = now.subtract(Duration(days: i));
      final key =
          '${day.year.toString().padLeft(4, '0')}-'
          '${day.month.toString().padLeft(2, '0')}-'
          '${day.day.toString().padLeft(2, '0')}';
      await habits.setDone('h1', key, true);
    }

    // The four surfaces below drew no number at all while they were empty, so
    // their guards could not fail: breaking Numerals left them green. One row
    // each is what makes them able to see a digit.
    // The recurring rule points at an account, so one has to exist.
    await DriftAccountRepository(db).save(
      Account(
        id: 'acc-1',
        name: 'المحفظة',
        type: AccountType.cash,
        currency: 'EGP',
        openingBalanceMinor: 500000,
        createdAt: now,
        updatedAt: now,
      ),
    );
    final extras = DriftFinanceExtrasRepository(db);
    await extras.saveDebt(
      Debt(
        id: 'd1',
        name: 'قرض العربية',
        amountMinor: 4500000,
        currency: 'EGP',
        direction: DebtDirection.owedByMe,
        dueDate: DateTime(2027, 3, 1),
        createdAt: now,
        updatedAt: now,
      ),
    );
    await extras.saveGoal(
      SavingsGoal(
        id: 'g1',
        name: 'لابتوب جديد',
        targetMinor: 6000000,
        savedMinor: 1250000,
        currency: 'EGP',
        targetDate: DateTime(2027, 6, 1),
        createdAt: now,
        updatedAt: now,
      ),
    );
    await extras.saveRecurring(
      RecurringRule(
        id: 'r1',
        type: 'expense',
        amountMinor: 15000,
        currency: 'EGP',
        accountId: 'acc-1',
        payee: 'الإنترنت',
        frequency: RecurrenceFrequency.monthly,
        nextRunAt: DateTime(2027, 1, 1),
        createdAt: now,
      ),
    );
    final meds = DriftMedicationRepository(db);
    await meds.saveMedication(
      Medication(
        id: 'm1',
        name: 'فيتامين د',
        dose: 'قرص',
        times: const ['08:00', '20:00'],
        startDate: now,
        stockCount: 24,
        createdAt: now,
      ),
    );
    // A taken dose today, so the adherence line is drawn and carries a number.
    await meds.recordDose(
      medicationId: 'm1',
      day: '2026-12-19',
      slot: '08:00',
      status: DoseStatus.taken,
    );
  });

  tearDown(() async => db.close());

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(412, 915),
  }) async {
    tester.view.physicalSize = Size(size.width * 3, size.height * 3);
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
          todayProvider.overrideWithValue(now),
          settingsProvider.overrideWith(
            (ref) => Stream.value(
              const AppSettings(languageCode: 'ar', themeMode: ThemeMode.light),
            ),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: const [
            AppStrings.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: child),
        ),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
  }

  void expectNoLatinDigits(
    WidgetTester tester,
    String surface, {
    Finder? within,
  }) {
    final fields = {
      for (final e in tester.allWidgets.whereType<EditableText>())
        e.controller.text,
    };
    final offenders = <String>[];
    final texts = within == null
        ? tester.allWidgets.whereType<Text>()
        : tester.widgetList<Text>(
            find.descendant(of: within, matching: find.byType(Text)),
          );
    for (final text in texts) {
      final value = text.data ?? text.textSpan?.toPlainText();
      if (value == null) continue;
      if (!_digit.hasMatch(value)) continue;
      if (fields.contains(value)) continue;
      if ((_allowed[surface] ?? const []).contains(value)) continue;
      offenders.add(value.replaceAll('\n', ' ⏎ '));
    }
    expect(
      offenders,
      isEmpty,
      reason: 'Latin digits on $surface: ${offenders.toSet().join(' | ')}',
    );
  }

  testWidgets('no Latin digits on the task board', (tester) async {
    await pump(tester, const TaskBoardPage());
    expectNoLatinDigits(tester, 'the task board');
  });

  testWidgets('no Latin digits on the habits tab', (tester) async {
    await pump(tester, const HabitsTab());
    expectNoLatinDigits(tester, 'the habits tab');
  });

  testWidgets('no Latin digits on the medication screen', (tester) async {
    await pump(tester, const MedicationPage());
    expectNoLatinDigits(tester, 'the medication screen');
  });

  testWidgets('no Latin digits on the budget card', (tester) async {
    await pump(
      tester,
      SingleChildScrollView(
        child: BudgetProgressCard(
          progress: BudgetProgress(
            budget: Budget(
              id: 'b1',
              periodKey: '2026-12',
              limitMinor: 900000,
              currency: 'EGP',
              createdAt: now,
              updatedAt: now,
            ),
            spentMinor: 1250000,
          ),
          currency: 'EGP',
        ),
      ),
    );
    expectNoLatinDigits(tester, 'the budget card');
  });

  testWidgets('no Latin digits on the spending chart', (tester) async {
    await pump(
      tester,
      SingleChildScrollView(
        child: CategoryPieChart(
          spend: const [
            CategorySpend(
              categoryId: 'c1',
              label: 'سوبر ماركت',
              colorHex: '#F06647',
              totalMinor: 145000,
            ),
            CategorySpend(
              categoryId: 'c2',
              label: 'إيجار',
              colorHex: '#2857EC',
              totalMinor: 600000,
            ),
          ],
          currency: 'EGP',
        ),
      ),
    );
    expectNoLatinDigits(tester, 'the spending chart');
  });

  testWidgets('no Latin digits on the debts tab', (tester) async {
    await pump(tester, const DebtsTab());
    expectNoLatinDigits(tester, 'the debts tab');
  });

  testWidgets('no Latin digits on the goals tab', (tester) async {
    await pump(tester, const GoalsTab());
    expectNoLatinDigits(tester, 'the goals tab');
  });

  testWidgets('no Latin digits on the recurring tab', (tester) async {
    await pump(tester, const RecurringTab());
    expectNoLatinDigits(tester, 'the recurring tab');
  });

  testWidgets('no Latin digits on the backup settings', (tester) async {
    await pump(
      tester,
      const SingleChildScrollView(child: BackupSection()),
    );
    expectNoLatinDigits(tester, 'the backup settings');
  });

  testWidgets('no Latin digits after a rejected backup password', (tester) async {
    // The same shape as the PIN below: the message only exists after the field
    // is refused, so a guard that builds the screen and stops never sees it.
    await pump(
      tester,
      const SingleChildScrollView(child: BackupSection()),
      size: const Size(412, 3000),
    );
    final strings = AppStrings(const Locale('ar'));
    final open = find.text(strings.t(L.backupCreate));
    expect(
      open,
      findsWidgets,
      reason: 'the backup section has to offer its create button',
    );
    await tester.ensureVisible(open.first);
    await tester.pumpAndSettle();
    await tester.tap(open.first);
    await tester.pumpAndSettle();

    // Three characters: shorter than either minimum, so the app refuses it and
    // draws the sentence that names the minimum.
    await tester.enterText(find.byType(TextField).first, 'abc');
    await tester.tap(find.text(strings.t(L.save)).last);
    await tester.pumpAndSettle();

    expect(
      find.byType(AlertDialog),
      findsOneWidget,
      reason: 'a refused password keeps the dialog open',
    );
    expectNoLatinDigits(
      tester,
      'the backup password dialog after a short password',
      within: find.byType(AlertDialog),
    );
  });

  testWidgets('no Latin digits after a rejected PIN', (tester) async {
    // The screen guards built each surface in its empty state, and the strings
    // a user reads at the worst moment are the ones that only appear after
    // they get something wrong. This one draws «الرمز من 4 إلى 8 أرقام» and was
    // invisible to every guard until it was fixed in aabf715.
    await pump(tester, const SettingsPage(), size: const Size(412, 4000));
    final strings = AppStrings(const Locale('ar'));
    final open = find.text(strings.t(L.lockSet));
    expect(
      open,
      findsOneWidget,
      reason: 'the lock section has to offer its button for this guard to run',
    );
    await tester.tap(open);
    await tester.pumpAndSettle();

    // Two digits: short enough for the app to refuse it, which is the state
    // the message is drawn in.
    await tester.enterText(find.byType(TextField).at(0), '12');
    await tester.enterText(find.byType(TextField).at(1), '12');
    await tester.tap(find.text(strings.t(L.save)));
    await tester.pumpAndSettle();

    expect(
      find.byType(AlertDialog),
      findsOneWidget,
      reason: 'a refused PIN keeps the dialog open so the message is readable',
    );
    expectNoLatinDigits(
      tester,
      'the lock dialog after a rejected PIN',
      within: find.byType(AlertDialog),
    );
  });

  testWidgets('no Latin digits in the About card', (tester) async {
    // The About card is the last section of the settings page and the page
    // scrolls, so the window is made tall enough to hold the whole page: the
    // check has to be about the card, not about how far the list happened to
    // build. The card carries the version, the developer credit and the
    // copyright line, which is where a Latin digit would hide.
    await pump(tester, const SettingsPage(), size: const Size(412, 4000));
    final about = find.text('حول التطبيق');
    expect(
      about,
      findsOneWidget,
      reason: 'the About card has to be in the tree for this guard to check it',
    );
    final card = find.ancestor(of: about, matching: find.byType(AppCard)).first;
    expectNoLatinDigits(tester, 'the About card', within: card);
  });

  testWidgets('no Latin digits in the split editor', (tester) async {
    // The split editor is a dialog opened from a transaction row. Its entry
    // point is public, so the guard opens it the way the row does instead of
    // leaving the surface to a screenshot.
    final categories = [
      for (var i = 0; i < 2; i++)
        Category(
          id: 'c$i',
          name: 'تصنيف $i',
          kind: CategoryKind.expense,
          colorHex: '#2857EC',
          iconKey: 'tag',
          createdAt: now,
        ),
    ];
    await pump(
      tester,
      Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () => showSplitEditor(
              context,
              txnId: 't1',
              totalMinor: 125050,
              currency: 'EGP',
              categories: categories,
              initial: const [],
            ),
            child: const Text('افتح'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    expect(
      find.text('تقسيم المعاملة'),
      findsWidgets,
      reason: 'the split editor has to be open for this guard to read it',
    );
    expectNoLatinDigits(tester, 'the split editor');
  });
}
