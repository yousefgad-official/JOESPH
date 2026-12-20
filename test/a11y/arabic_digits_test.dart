// The Arabic digit gate.
//
// WHAT IT COVERS: the fourteen sections reachable through AppSection, each
// rendered with real records in a real (in-memory) database. An empty screen
// passes a text gate without testing anything, which is how a Latin 21:24 in
// the media library slipped through a green run, so the seed below is part of
// the gate and not decoration.
//
// WHAT IT DOES NOT COVER, and why (an exception list, not an oversight):
//
//  - The 24 screens pushed with MaterialPageRoute (note, task, event and
//    transaction editors, the adhkar chapter page, the reader, the media
//    player). The Arabic amount-entry hint has a focused widget test in
//    test/widget/app_flow_test.dart; the other pushed screens need a tap to
//    open, which a rendering test does not do. The independent tap-through
//    review covers them by pressing every control on every screen.
//  - The 34 sheets and dialogs (the add sheet, the tools sheet, the home
//    customiser, the pickers). Same reason.
//  - Media and documents: the rows in the database point at files on disk,
//    and the numbers on those screens (a duration, a page count, a size) come
//    from the file itself. A fixture row without a file renders the empty
//    state, so those two screens are checked with real files in the shots.
//  - The assistant's not-configured state: it needs a second render with no
//    API key. Until that exists here, it is checked by
//    test/widget/assistant_settings_note_test.dart.
//
// Every screen is rendered in Arabic and every string in the widget tree is
// read. A Latin digit anywhere fails the test unless the screen and the string
// are named in [_allowed]. The user's rule: on an Arabic screen a number is
// written in Arabic-Indic digits. It broke three times in one day (a trend
// label, a badge, the header date), so a test holds it instead of an eye.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/l10n/keys.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_assistant_repository.dart';
import 'package:joesph/data/repositories/drift_audit_repository.dart';
import 'package:joesph/data/repositories/drift_note_repository.dart';
import 'package:joesph/data/repositories/drift_budget_repository.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_event_repository.dart';
import 'package:joesph/data/repositories/drift_habit_repository.dart';
import 'package:joesph/data/repositories/drift_task_repository.dart';
import 'package:joesph/data/repositories/drift_transaction_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:joesph/features/worship/adhkar_library.dart';
import 'package:joesph/domain/models/budget.dart';
import 'package:joesph/domain/models/calendar_event.dart';
import 'package:joesph/domain/models/habit.dart';
import 'package:joesph/domain/models/note.dart';
import 'package:joesph/domain/models/task_item.dart';
import 'package:joesph/domain/models/txn.dart';
import 'package:material_ui/material_ui.dart';

/// Latin digits that are allowed on purpose, keyed by screen name. Every entry
/// is a decision, not an oversight: name the string and say why.
const Map<String, List<String>> _allowed = {
  // A copyright notice is a legal line drawn left to right, with the year as
  // the ASCII year next to a Latin brand name. Converting the digits would
  // break the one line on the screen that is deliberately not Arabic.
  'settings-bottom': ['© 2026 JOESPH — كل الحقوق محفوظة'],
};

final _digit = RegExp(r'[0-9]');

/// A small but real set of records: an account with two transactions, a task
/// with a due date, an event, a habit and a budget. Without them the screens
/// draw empty states, and an empty state has almost no numbers to check.
Future<void> _seed(AppDatabase db, DateTime now) async {
  await DriftAccountRepository(db).save(
    Account(
      id: 'acc-bank',
      name: 'البنك الأهلي',
      type: AccountType.bank,
      openingBalanceMinor: 1950000,
      currency: 'EGP',
      createdAt: now,
      updatedAt: now,
    ),
  );
  final cats = await DriftCategoryRepository(db).getCategories();
  final expense = cats.where((c) => c.kind.name == 'expense').toList();
  final txns = DriftTransactionRepository(db);
  Future<void> txn(String id, TxnType type, int minor, int day, String payee) =>
      txns.save(
        Txn(
          id: id,
          type: type,
          amountMinor: minor,
          currency: 'EGP',
          occurredAt: DateTime(2026, 12, day, 12),
          accountId: 'acc-bank',
          categoryId: type == TxnType.expense && expense.isNotEmpty
              ? expense.first.id
              : null,
          payee: payee,
          createdAt: now,
          updatedAt: now,
        ),
      );
  await txn('t1', TxnType.income, 1850000, 1, 'الراتب');
  await txn('t2', TxnType.expense, 145000, 3, 'سوبر ماركت');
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
  // A second, finished task and a second event: a column or a counter that
  // only ever sees one row can read "1" and look right while being wrong.
  await DriftTaskRepository(db).save(
    TaskItem(
      id: 'k2',
      title: 'مراجعة تقرير المشروع',
      priority: TaskPriority.low,
      status: TaskStatus.done,
      dueAt: DateTime(2026, 12, 19, 9),
      completedAt: now,
      createdAt: now,
      updatedAt: now,
    ),
  );
  await DriftEventRepository(db).save(
    CalendarEvent(
      id: 'e2',
      title: 'موعد دكتور الأسنان',
      startsAt: DateTime(2026, 12, 19, 13),
      endsAt: DateTime(2026, 12, 19, 14),
      createdAt: now,
      updatedAt: now,
    ),
  );
  final notes = DriftNoteRepository(db);
  await notes.saveFolder(
    Folder(id: 'f1', name: 'شغل', createdAt: now),
  );
  await notes.save(
    Note(
      id: 'n1',
      title: 'ملاحظات الاجتماع',
      body: 'المراجعة يوم ١٩ والتسليم بعدها.',
      folderId: 'f1',
      tags: const ['شغل'],
      createdAt: now,
      updatedAt: now,
    ),
  );
  final assistant = DriftAssistantRepository(db);
  await assistant.addMessage('user', 'إيه أكتر حاجة صرفت فيها الشهر ده؟');
  await assistant.addMessage('assistant', 'أكتر بند هو الإيجار.');
  final audit = DriftAuditRepository(db);
  await audit.record('task', 'أضفت مهمة: مراجعة تقرير المشروع');
  await audit.record('finance', 'سجلت مصروف: سوبر ماركت');
}

class _Section extends AppSectionNotifier {
  _Section(this.section);
  final AppSection section;
  @override
  AppSection build() => section;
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

  /// The screens the app can open, each rendered in Arabic.
  const screens = <(AppSection, String)>[
    (AppSection.home, 'dashboard'),
    (AppSection.tasks, 'tasks'),
    (AppSection.finance, 'finance'),
    (AppSection.calendar, 'calendar'),
    (AppSection.adhkar, 'adhkar'),
    (AppSection.assistant, 'assistant'),
    (AppSection.search, 'search'),
    (AppSection.settings, 'settings'),
    (AppSection.notes, 'notes'),
    (AppSection.health, 'health'),
    (AppSection.media, 'media'),
    (AppSection.documents, 'documents'),
    (AppSection.qr, 'qr'),
  ];

  for (final (section, name) in screens) {
    testWidgets('no Latin digits on the Arabic $name screen', (tester) async {
      tester.view.physicalSize = const Size(412 * 3, 915 * 3);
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
            todayProvider.overrideWithValue(now),
            settingsProvider.overrideWith(
              (ref) => Stream.value(
                const AppSettings(languageCode: 'ar', themeMode: ThemeMode.light),
              ),
            ),
            appSectionProvider.overrideWith(() => _Section(section)),
            // The shipped JSON, read from disk: an asset load never finishes
            // under fake async, and the tab would show a spinner with no text
            // in it, which would pass a text gate without testing anything.
            adhkarLibraryProvider.overrideWith(
              (ref) => [
                ...AdhkarLibrary.parse(
                  File(AdhkarLibrary.assetPath).readAsStringSync(),
                ),
                ...AdhkarLibrary.parseExtra(
                  File(AdhkarLibrary.extraAssetPath).readAsStringSync(),
                ),
              ],
            ),
          ],
          child: const JoesphApp(),
        ),
      );
      // Bounded pumps: a screen with a live clock never settles.
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }

      final fields = {
        for (final e in tester.allWidgets.whereType<EditableText>())
          e.controller.text,
      };
      final offenders = <String>[];
      for (final text in tester.allWidgets.whereType<Text>()) {
        final value = text.data ?? text.textSpan?.toPlainText();
        if (value == null) continue;
        if (!_digit.hasMatch(value)) continue;
        if (fields.contains(value)) continue;
        if ((_allowed[name] ?? const []).contains(value)) continue;
        offenders.add(value.replaceAll('\n', ' ⏎ '));
      }
      expect(
        offenders,
        isEmpty,
        reason:
            'Latin digits on the Arabic $name screen: '
            '${offenders.toSet().join(' | ')}',
      );
    });
  }

  // An exception list only stays honest while it is short and every entry has
  // a reason. This fails the moment a second one is added, so whoever adds it
  // has to change a number in a test and the change is visible in review.
  test('the exception list is one entry, and it says why', () {
    expect(_allowed.length, 1);
    expect(_allowed.keys.single, 'settings-bottom');
  });

  // The sections above are what the bar and the tools sheet open. The rest of
  // the app sits one tap further in — a tab inside a section, or a card at the
  // bottom of a long page — and a screen the gate never opens is where a Latin
  // number can sit for months. The tasbeeh counter did exactly that: the whole
  // screen counted 0 · 33 · 1000 in Latin while this file was green.
  //
  // Each entry says where the tap goes and why that surface is not a section.
  const surfaces = <(AppSection, String, String?, String)>[
    (AppSection.adhkar, 'tasbeeh', L.tasbeehTab, 'the counter is a tab'),
    (AppSection.adhkar, 'prayer-times', L.prayerTab, 'the times are a tab'),
    (AppSection.notes, 'habits', L.habitsTab, 'habits are a tab'),
    (AppSection.settings, 'settings-bottom', null, 'the change log is at the end'),
  ];

  for (final (section, name, tabLabel, why) in surfaces) {
    testWidgets('no Latin digits on the Arabic $name surface ($why)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(412 * 3, 915 * 3);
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
            todayProvider.overrideWithValue(now),
            settingsProvider.overrideWith(
              (ref) => Stream.value(
                const AppSettings(languageCode: 'ar', themeMode: ThemeMode.light),
              ),
            ),
            appSectionProvider.overrideWith(() => _Section(section)),
            adhkarLibraryProvider.overrideWith(
              (ref) => [
                ...AdhkarLibrary.parse(
                  File(AdhkarLibrary.assetPath).readAsStringSync(),
                ),
                ...AdhkarLibrary.parseExtra(
                  File(AdhkarLibrary.extraAssetPath).readAsStringSync(),
                ),
              ],
            ),
          ],
          child: const JoesphApp(),
        ),
      );
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }

      final strings = tester.element(find.byType(Scaffold).first).strings;
      if (tabLabel != null) {
        await tester.tap(find.text(strings.t(tabLabel)).last);
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 120));
        }
      } else {
        // The change log is the last card: scroll to it the way a thumb does.
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 120));
        }
      }

      final fields = {
        for (final e in tester.allWidgets.whereType<EditableText>())
          e.controller.text,
      };
      final offenders = <String>[];
      for (final text in tester.allWidgets.whereType<Text>()) {
        final value = text.data ?? text.textSpan?.toPlainText();
        if (value == null) continue;
        if (!_digit.hasMatch(value)) continue;
        if (fields.contains(value)) continue;
        if ((_allowed[name] ?? const []).contains(value)) continue;
        offenders.add(value.replaceAll('\n', ' ⏎ '));
      }
      expect(
        offenders,
        isEmpty,
        reason:
            'Latin digits on the Arabic $name surface: '
            '${offenders.toSet().join(' | ')}',
      );
    });
  }
}
