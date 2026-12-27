// Renders the real app to PNG files: one image per screen and variant.
//
// Run with:  flutter test --update-goldens test/shots/shot_test.dart
//
// The images come from the real widget tree: the shell, the providers, the
// widgets the user runs, reading a seeded local database. They are not mock-ups.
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
import 'package:joesph/data/repositories/drift_audit_repository.dart';
import 'package:joesph/data/repositories/drift_budget_repository.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_event_repository.dart';
import 'package:joesph/data/repositories/drift_habit_repository.dart';
import 'package:joesph/data/repositories/drift_task_repository.dart';
import 'package:joesph/data/repositories/drift_transaction_repository.dart';
import 'package:joesph/data/repositories/drift_assistant_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/media_item.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/theme/app_theme.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:joesph/features/documents/reader_page.dart';
import 'package:joesph/features/worship/adhkar_library.dart';
import 'package:joesph/domain/models/book.dart';
import 'package:joesph/data/repositories/memory_book_repository.dart';
import 'package:joesph/domain/models/budget.dart';
import 'package:joesph/features/documents/book_outline.dart';
import 'package:joesph/features/tasks/task_board_page.dart';
import 'package:joesph/features/documents/book_search_sheet.dart';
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

/// Opens the book search over an empty page so the sheet itself is captured.
class _SearchSheetPreview extends StatelessWidget {
  const _SearchSheetPreview();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Builder(
      builder: (inner) => Center(
        child: TextButton(
          onPressed: () => showModalBottomSheet<int>(
            context: inner,
            isScrollControlled: true,
            useSafeArea: true,
            builder: (_) => BookSearchSheet(
              total: 586,
              autofocus: false,
              loadPageText: (number) async => switch (number) {
                12 || 51 || 52 => 'باب فضل الصَّلَاة على وقتها ومن تركها',
                88 => 'والصلاة على النبي صلى الله عليه وسلم',
                130 => 'الصلاه في جماعة تفضل صلاة الفذ',
                _ => 'باب في الأذكار',
              },
            ),
          ),
          child: const Text('open'),
        ),
      ),
    ),
  );
}

/// Books for the capture only. The app ships an empty library, so this is what
/// lets the row design (a book on the device, a book whose file went missing)
/// be seen at all. Titles, authors, page counts and sizes are the user's own.
class _FixtureBooks extends MemoryBookRepository {
  _FixtureBooks()
    : super(
        books: const [
          Book(
            id: 'b1',
            title: 'كتاب التوحيد',
            author: 'محمد بن عبد الوهاب',
            pages: 168,
            sizeBytes: 3250586,
            filePath: '/device/books/tawheed.pdf',
            lastPage: 42,
          ),
          Book(
            id: 'b2',
            title: 'صحيح الترغيب والترهيب',
            author: 'ابن رجب الحنبلي',
            pages: 586,
            sizeBytes: 11324621,
            filePath: '/device/books/targheeb.pdf',
            lastPage: 120,
          ),
          Book(
            id: 'b3',
            title: 'شرح الأربعين النووية',
            author: 'ابن عثيمين',
            pages: 458,
            sizeBytes: 9017754,
            filePath: '/device/books/arbaeen.pdf',
          ),
          Book(
            id: 'b4',
            title: 'رياض الصالحين',
            author: 'النووي',
            pages: 552,
            sizeBytes: 12373197,
          ),
        ],
      );

  static Book get sample => const Book(
    id: 'b1',
    title: 'كتاب التوحيد',
    author: 'محمد بن عبد الوهاب',
    pages: 168,
    sizeBytes: 3250586,
    filePath: '/device/books/tawheed.pdf',
    lastPage: 42,
  );
}

class _Section extends AppSectionNotifier {
  _Section(this.section);
  final AppSection section;

  @override
  AppSection build() => section;
}

var _booksFixture = false;
var _mediaFixture = false;

/// A small library of the user's own files: real Arabic titles, real lengths,
/// one favourite. The screen reads these through the repository provider.
final _mediaItems = <MediaItem>[
  MediaItem(
    id: 'm1',
    path: '/storage/emulated/0/Download/lecture-4.mp3',
    title: 'محاضرة التوحيد — الدرس الرابع',
    kind: MediaKind.audio,
    durationMs: 3612000,
    positionMs: 1284000,
    favourite: true,
    playedCount: 6,
    addedAt: DateTime(2026, 12, 10, 20, 15),
  ),
  MediaItem(
    id: 'm2',
    path: '/storage/emulated/0/Download/alkahf.mp3',
    title: 'سورة الكهف — تلاوة',
    kind: MediaKind.audio,
    durationMs: 2745000,
    playedCount: 2,
    addedAt: DateTime(2026, 12, 8, 6, 40),
  ),
  MediaItem(
    id: 'm3',
    path: '/storage/emulated/0/Download/review.mp4',
    title: 'مراجعة المشروع — اجتماع',
    kind: MediaKind.video,
    durationMs: 1980000,
    positionMs: 640000,
    speedPermille: 1500,
    playedCount: 1,
    addedAt: DateTime(2026, 12, 5, 13, 5),
  ),
  MediaItem(
    id: 'm4',
    path: '/storage/emulated/0/Download/english-12.mp3',
    title: 'تعلم الإنجليزية — الحلقة 12',
    kind: MediaKind.audio,
    durationMs: 1236000,
    addedAt: DateTime(2026, 11, 28, 9, 30),
  ),
];

/// The media screen owns an AudioPlayer, and a test has no device audio
/// service: without this the screen throws before it paints. The stub answers
/// the player's channels and keeps its event streams open.
void _stubAudioPlayer() {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
    const MethodChannel('xyz.luan/audioplayers'),
    (call) async {
      switch (call.method) {
        case 'create':
          // The player names its event channel after this id, so the stream
          // stub has to be registered now, before it listens.
          final id = call.arguments is Map
              ? (call.arguments as Map)['playerId'] as String?
              : call.arguments as String?;
          if (id != null) {
            messenger.setMockStreamHandler(
              EventChannel('xyz.luan/audioplayers/events/$id'),
              MockStreamHandler.inline(onListen: (args, sink) {}),
            );
          }
          return 1;
        case 'getDuration':
        case 'getCurrentPosition':
          return 0;
        case 'isPlaying':
          return false;
        default:
          return null;
      }
    },
  );
  messenger.setMockMethodCallHandler(
    const MethodChannel('xyz.luan/audioplayers.global'),
    (call) async => call.method == 'init' ? 1 : null,
  );
  for (final channel in const [
    'xyz.luan/audioplayers/events/1',
    'xyz.luan/audioplayers.global/events',
  ]) {
    messenger.setMockStreamHandler(
      EventChannel(channel),
      MockStreamHandler.inline(onListen: (args, sink) => sink.success(null)),
    );
  }
  // The player names its event channel after a fresh uuid, so it cannot be
  // stubbed by name ahead of time. Only those reports are dropped: any other
  // error still reaches the test.
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exception.toString().contains('audioplayers')) return;
    previous?.call(details);
  };
}

void main() {
  final now = DateTime(2026, 12, 19, 9, 41);
  late AppDatabase db;

  setUpAll(() async {
    _stubAudioPlayer();
    // The families the theme asks for, by the names it asks for: a renamed
    // family that the test does not load draws every Arabic letter as a box.
    await _loadFont('Tajawal', [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Medium.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
    ]);
    await _loadFont('Montserrat', [
      'assets/fonts/Montserrat-400.ttf',
      'assets/fonts/Montserrat-500.ttf',
      'assets/fonts/Montserrat-600.ttf',
      'assets/fonts/Montserrat-700.ttf',
      'assets/fonts/Montserrat-800.ttf',
    ]);
    await _loadFont('Cairo', ['assets/fonts/Cairo-400.ttf']);
    // The icon font ships with the SDK, not with the app: a widget test has to
    // load it or every icon renders as an empty box.
    final iconFont = File(
      '${Platform.environment['FLUTTER_ROOT'] ?? '/home/sandbox/sdk/flutter'}'
      '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (iconFont.existsSync()) {
      await _loadFont('MaterialIcons', [iconFont.path]);
    }
  });

  setUp(() async {
    debugDisableShadows = false;
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();

    final accounts = DriftAccountRepository(db);
    await accounts.save(
      Account(
        id: 'acc-cash',
        name: 'المحفظة النقدية',
        type: AccountType.cash,
        openingBalanceMinor: 420000,
        currency: 'EGP',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await accounts.save(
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

    final categories = await DriftCategoryRepository(db).getCategories();
    final expenseCats = categories
        .where((c) => c.kind.name == 'expense')
        .toList();
    String cat(int i) =>
        expenseCats.isEmpty ? '' : expenseCats[i % expenseCats.length].id;

    final txns = DriftTransactionRepository(db);
    Future<void> add(
      String id,
      TxnType type,
      int minor,
      int day,
      String payee,
      int catIndex,
    ) => txns.save(
      Txn(
        id: id,
        type: type,
        amountMinor: minor,
        currency: 'EGP',
        occurredAt: DateTime(2026, 12, day, 12),
        accountId: 'acc-bank',
        categoryId: type == TxnType.expense ? cat(catIndex) : null,
        payee: payee,
        createdAt: now,
        updatedAt: now,
      ),
    );

    await add('t1', TxnType.income, 1850000, 1, 'الراتب', 0);
    await add('t2', TxnType.expense, 145000, 3, 'سوبر ماركت سعودي', 0);
    await add('t3', TxnType.expense, 38000, 5, 'كافيه دي نور', 1);
    await add('t4', TxnType.expense, 62000, 8, 'بنزين', 2);
    await add('t5', TxnType.expense, 550000, 10, 'إيجار الشقة', 3);
    await add('t6', TxnType.expense, 24000, 14, 'اشتراك الإنترنت', 4);
    await add('t7', TxnType.expense, 17500, 16, 'أوبر', 5);

    // Real records through the real repository, so the agent's activity list
    // shows what the app actually wrote, not text invented for a picture.
    // Pinned, like the provider override below: the row is drawn with its
    // timestamp, and a golden that holds the minute it was generated can never
    // pass twice.
    final audit = DriftAuditRepository(db, now: () => now);
    await audit.record('task', 'أضفت مهمة: مراجعة تقرير المشروع');
    await audit.record('finance', 'سجلت مصروف: سوبر ماركت سعودي ١٤٥٠');
    await audit.record('agent_permission', 'قراءة المالية: اتفعلت');

    final budgets = DriftBudgetRepository(db);
    await budgets.save(
      Budget(
        id: 'b1',
        periodKey: '2026-12',
        limitMinor: 900000,
        currency: 'EGP',
        createdAt: now,
        updatedAt: now,
      ),
    );
    for (var i = 0; i < 2 && i < expenseCats.length; i++) {
      await budgets.save(
        Budget(
          id: 'b${i + 2}',
          periodKey: '2026-12',
          categoryId: expenseCats[i].id,
          limitMinor: i == 0 ? 400000 : 120000,
          currency: 'EGP',
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    final tasks = DriftTaskRepository(db);
    final projects = [
      Project(id: 'p1', name: 'شغل', colorHex: '#2857EC', createdAt: now),
      Project(id: 'p2', name: 'بيت', colorHex: '#F06647', createdAt: now),
    ];
    for (final project in projects) {
      await tasks.saveProject(project);
    }
    Future<void> task(
      String id,
      String title,
      int? hour,
      TaskPriority priority,
      TaskStatus status,
      String project,
      int day,
    ) => tasks.save(
      TaskItem(
        id: id,
        title: title,
        projectId: project,
        priority: priority,
        status: status,
        dueAt: DateTime(2026, 12, day, hour ?? 12),
        completedAt: status == TaskStatus.done ? now : null,
        createdAt: now,
        updatedAt: now,
      ),
    );

    await task(
      'k1',
      'مراجعة تقرير المشروع',
      11,
      TaskPriority.high,
      TaskStatus.open,
      'p1',
      19,
    );
    await task(
      'k2',
      'مكالمة مع أحمد عن العرض',
      14,
      TaskPriority.normal,
      TaskStatus.open,
      'p1',
      19,
    );
    await task(
      'k3',
      'دفع فاتورة الكهرباء',
      20,
      TaskPriority.high,
      TaskStatus.open,
      'p2',
      17,
    );
    await task(
      'k4',
      'تمرين الجيم',
      18,
      TaskPriority.normal,
      TaskStatus.done,
      'p2',
      19,
    );
    await task(
      'k5',
      'قراءة ٢٠ صفحة',
      22,
      TaskPriority.low,
      TaskStatus.open,
      'p2',
      20,
    );
    await task(
      'k6',
      'ترتيب المكتب',
      10,
      TaskPriority.low,
      TaskStatus.done,
      'p2',
      19,
    );

    final events = DriftEventRepository(db);
    Future<void> event(
      String id,
      String title,
      int startHour,
      int endHour,
      String? place,
    ) => events.save(
      CalendarEvent(
        id: id,
        title: title,
        location: place,
        startsAt: DateTime(2026, 12, 19, startHour),
        endsAt: DateTime(2026, 12, 19, endHour),
        createdAt: now,
        updatedAt: now,
      ),
    );

    await event('e1', 'اجتماع الفريق', 10, 11, 'أونلاين');
    await event('e2', 'موعد دكتور الأسنان', 13, 14, 'عيادة النيل');
    await event('e3', 'عشاء مع العيلة', 20, 22, 'المنصورة');

    final habits = DriftHabitRepository(db);
    for (final habit in [
      ('h1', 'قراءة', '1111111'),
      ('h2', 'رياضة', '1010100'),
      ('h3', 'ماء ٢ لتر', '1111111'),
    ]) {
      await habits.saveHabit(
        Habit(id: habit.$1, name: habit.$2, schedule: habit.$3, createdAt: now),
      );
    }
    for (var back = 0; back < 5; back++) {
      for (final id in ['h1', 'h3']) {
        await habits.setDone(
          id,
          '2026-12-${(19 - back).toString().padLeft(2, '0')}',
          true,
        );
      }
    }

    final assistant = DriftAssistantRepository(db);
    await assistant.addMessage('user', 'إيه أكتر حاجة صرفت فيها الشهر ده؟');
    await assistant.addMessage(
      'assistant',
      'أكتر بند هو الإيجار: ٥٥٠٠ ج.م من أصل ٩٨٥٠ ج.م صرفتهم الشهر ده، '
          'وبعده السوبر ماركت بـ ١٤٥٠ ج.م.',
    );
    await assistant.addMessage('user', 'فاضل كام في ميزانية الشهر؟');
    await assistant.addMessage(
      'assistant',
      'فاضل ٢٦٥٠ ج.م من ميزانية ١٢٥٠٠ ج.م، يعني استهلكت حوالي ٧٩٪.',
    );
  });

  tearDown(() async {
    debugDisableShadows = true;
    await db.close();
  });

  /// A screen with a live clock (a `Timer.periodic`, an `AnimationController`
  /// that repeats) never settles, so `pumpAndSettle` throws "timed out". The
  /// only ones today are the prayer countdown (prayer_tab.dart:34) and the
  /// loading skeleton (app_states.dart:174). Capture those with a bounded
  /// `pump()` instead. Anything new that ticks needs the same treatment.
  Future<void> shoot(
    WidgetTester tester, {
    required AppSection section,
    required String language,
    required ThemeMode mode,
    required String name,
    Future<void> Function(WidgetTester tester)? type,
  }) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(() async {
      // The media screen asks for an audio player the moment it opens, and a
      // test has no device audio service. The player names its event channel
      // after a fresh uuid, so only those reports are dropped here; every other
      // error still fails the shot.
      final previousOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        if (details.exception.toString().contains('audioplayers')) return;
        previousOnError?.call(details);
      };
      addTearDown(() => FlutterError.onError = previousOnError);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          // The audit row on the settings screen carries the time it was
          // written. Pinned here, or the golden holds the minute it was made
          // and fails on the next run.
          auditRepositoryProvider.overrideWithValue(
            DriftAuditRepository(db, now: () => now),
          ),
          splashDurationProvider.overrideWithValue(Duration.zero),
          todayProvider.overrideWithValue(now),
          settingsProvider.overrideWith(
            (ref) => Stream.value(
              AppSettings(languageCode: language, themeMode: mode),
            ),
          ),
          appSectionProvider.overrideWith(() => _Section(section)),
          // The library is read from the shipped JSON, not through
          // rootBundle: an asset load never completes under fake async, and
          // the adhkar tab would sit on its spinner for ever.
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
          if (_booksFixture)
            bookRepositoryProvider.overrideWithValue(_FixtureBooks()),
          if (_mediaFixture)
            mediaItemsProvider.overrideWith((ref) => Stream.value(_mediaItems)),
        ],
        child: const JoesphApp(),
      ),
    );
    // A section that shows a live clock (the prayer countdown) never settles,
    // so the first frames are pumped with a bound rather than waited for.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // Asset images decode asynchronously; without this the logo is an empty
    // white tile in every capture.
    final appContext = tester.element(find.byType(MaterialApp));
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/brand/app_icon.png'),
        appContext,
      );
    });
    await tester.pumpAndSettle();
    // Let a transient snackbar (a budget alert, for instance) expire before the
    // frame is captured: the screenshot is of the screen, not of a notification.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    if (type != null) {
      await type(tester);
      // A screen with a live clock (the prayer countdown) never settles, so
      // the last frames are pumped rather than waited for.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
    // Restored inside the test body: the framework checks its painting debug
    // flags after the body returns, before tearDown runs.
    debugDisableShadows = true;
  }

  /// Captures one screen on its own, for a page that is pushed rather than
  /// reached through the shell tabs (the reader, for instance).
  Future<void> shootScreen(
    WidgetTester tester, {
    required Widget screen,
    required String language,
    required ThemeMode mode,
    required String name,
    Future<void> Function(WidgetTester tester)? type,
  }) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(
            (ref) => Stream.value(
              AppSettings(languageCode: language, themeMode: mode),
            ),
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(languageCode: language),
          darkTheme: AppTheme.dark(languageCode: language),
          themeMode: mode,
          locale: Locale(language),
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: const [
            AppStrings.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: screen,
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (type != null) {
      await type(tester);
      await tester.pumpAndSettle();
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
    debugDisableShadows = true;
  }

  for (final variant in const [
    ('ar', 'light', ThemeMode.light),
    ('ar', 'dark', ThemeMode.dark),
    ('en', 'light', ThemeMode.light),
    ('en', 'dark', ThemeMode.dark),
  ]) {
    final (lang, theme, mode) = variant;
    for (final screen in const [
      (AppSection.home, 'dashboard'),
      (AppSection.tasks, 'tasks'),
      (AppSection.calendar, 'calendar'),
      (AppSection.finance, 'finance'),
      (AppSection.assistant, 'assistant'),
      (AppSection.search, 'search'),
      (AppSection.settings, 'settings'),
    ]) {
      testWidgets('${screen.$2}-$lang-$theme', (tester) async {
        await shoot(
          tester,
          section: screen.$1,
          language: lang,
          mode: mode,
          name: 'joesph-${screen.$2}-$lang-$theme-v2',
        );
      });
    }
  }
  testWidgets('search-query-ar-light', (tester) async {
    await shoot(
      tester,
      section: AppSection.search,
      language: 'ar',
      mode: ThemeMode.light,
      name: 'joesph-search-query-ar-light-v2',
      type: (tester) async {
        await tester.enterText(find.byType(TextField).first, 'مشروع');
        await tester.pump(const Duration(milliseconds: 300));
      },
    );
  });
  testWidgets('settings-scrolled-ar-light', (tester) async {
    await shoot(
      tester,
      section: AppSection.settings,
      language: 'ar',
      mode: ThemeMode.light,
      name: 'joesph-settings-lower-ar-light-v2',
      type: (tester) async {
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -1500),
        );
        await tester.pump(const Duration(milliseconds: 400));
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -1500),
        );
        await tester.pump(const Duration(milliseconds: 400));
      },
    );
  });
  testWidgets('settings-middle-ar-light', (tester) async {
    await shoot(
      tester,
      section: AppSection.settings,
      language: 'ar',
      mode: ThemeMode.light,
      name: 'joesph-settings-middle-ar-light-v2',
      type: (tester) async {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -760));
        await tester.pump(const Duration(milliseconds: 400));
      },
    );
  });
  // Every screen, both themes, both directions. These six used to be captured
  // in Arabic light only, so a dark-mode defect on them had no picture to show
  // it; the design brief asks for light and dark of each screen.
  for (final variant in const [
    ('ar', 'light', ThemeMode.light),
    ('ar', 'dark', ThemeMode.dark),
    ('en', 'light', ThemeMode.light),
    ('en', 'dark', ThemeMode.dark),
  ]) {
    final (lang, theme, mode) = variant;
    for (final screen in const [
      (AppSection.notes, 'notes'),
      (AppSection.documents, 'documents'),
      (AppSection.health, 'health'),
      (AppSection.adhkar, 'adhkar'),
      (AppSection.qr, 'qr'),
      (AppSection.media, 'media'),
    ]) {
      testWidgets('${screen.$2}-$lang-$theme', (tester) async {
        await shoot(
          tester,
          section: screen.$1,
          language: lang,
          mode: mode,
          name: 'joesph-${screen.$2}-$lang-$theme-v2',
        );
      });
    }
  }
  // The task board on a phone: the three numbers in one row, then the list of
  // the status picked below them.
  testWidgets('board-ar-light', (tester) async {
    await shootScreen(
      tester,
      screen: Scaffold(
        appBar: AppBar(title: const Text('لوحة المهام')),
        body: PhoneTaskBoard(
          today: DateTime(2026, 12, 27, 9),
          onMove: (_, _) {},
          onOpen: (_) {},
          tasks: [
            TaskItem(
              id: 't1',
              title: 'مراجعة الميزانية الشهرية',
              createdAt: DateTime(2026, 12, 20),
              updatedAt: DateTime(2026, 12, 20),
              dueAt: DateTime(2026, 12, 27, 18),
            ),
            TaskItem(
              id: 't2',
              title: 'تجديد الاشتراكات',
              createdAt: DateTime(2026, 12, 21),
              updatedAt: DateTime(2026, 12, 21),
              dueAt: DateTime(2026, 12, 24, 10),
            ),
            TaskItem(
              id: 't3',
              title: 'مكالمة مع المهندس',
              createdAt: DateTime(2026, 12, 22),
              updatedAt: DateTime(2026, 12, 22),
            ),
          ],
        ),
      ),
      language: 'ar',
      mode: ThemeMode.light,
      name: 'joesph-board-ar-light-v2',
    );
  });

  // The contents drawer and the search are the two surfaces the reader gained,
  // so each is captured on its own.
  testWidgets('reader-outline-ar-light', (tester) async {
    await shootScreen(
      tester,
      screen: ReaderPage(
        book: _FixtureBooks.sample,
        previewOnly: true,
        previewOutline: const [
          ReaderOutlineEntry(title: 'المقدمة', page: 3),
          ReaderOutlineEntry(title: 'باب التوحيد', page: 9),
          ReaderOutlineEntry(title: 'فضل التوحيد', page: 12, depth: 1),
          ReaderOutlineEntry(title: 'ما جاء في الشرك', page: 21, depth: 1),
          ReaderOutlineEntry(title: 'باب الصلاة', page: 44),
          ReaderOutlineEntry(title: 'فضل الصلاة على وقتها', page: 51, depth: 1),
          ReaderOutlineEntry(title: 'الخاتمة', page: 160),
        ],
      ),
      language: 'ar',
      mode: ThemeMode.light,
      name: 'joesph-reader-outline-ar-light-v2',
      type: (tester) async {
        await tester.tap(find.byIcon(Icons.list_alt));
        await tester.pumpAndSettle();
      },
    );
  });

  testWidgets('reader-search-ar-light', (tester) async {
    await shootScreen(
      tester,
      screen: const _SearchSheetPreview(),
      language: 'ar',
      mode: ThemeMode.light,
      name: 'joesph-reader-search-ar-light-v2',
      type: (tester) async {
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'الصلاة');
        await tester.tap(find.byIcon(Icons.search).last);
        await tester.pumpAndSettle();
      },
    );
  });

  for (final variant in const [
    ('ar', 'light', ThemeMode.light),
    ('en', 'dark', ThemeMode.dark),
  ]) {
    final (lang, theme, mode) = variant;
    testWidgets('reading-empty-$lang-$theme', (tester) async {
      await shoot(
        tester,
        section: AppSection.documents,
        language: lang,
        mode: mode,
        name: 'joesph-reading-empty-$lang-$theme-v2',
        type: (tester) async {
          await tester.tap(
            find.text(lang == 'ar' ? 'القراءة' : 'Reading').first,
          );
          await tester.pumpAndSettle();
        },
      );
    });
    testWidgets('reading-library-$lang-$theme', (tester) async {
      _booksFixture = true;
      addTearDown(() => _booksFixture = false);
      await shoot(
        tester,
        section: AppSection.documents,
        language: lang,
        mode: mode,
        name: 'joesph-reading-library-$lang-$theme-v2',
        type: (tester) async {
          await tester.tap(
            find.text(lang == 'ar' ? 'القراءة' : 'Reading').first,
          );
          await tester.pumpAndSettle();
        },
      );
    });
  }
  // The library with the user's own files in it, so the rows are reviewed as
  // they will look, not only the empty state.
  for (final variant in const [
    ('ar', 'light', ThemeMode.light),
    ('en', 'dark', ThemeMode.dark),
  ]) {
    final (lang, theme, mode) = variant;
    testWidgets('media-library-$lang-$theme', (tester) async {
      _mediaFixture = true;
      addTearDown(() => _mediaFixture = false);
      await shoot(
        tester,
        section: AppSection.media,
        language: lang,
        mode: mode,
        name: 'joesph-media-library-$lang-$theme-v2',
      );
    });
  }

  // The reader is a pushed screen, so it is captured on its own.
  for (final variant in const [
    ('ar', 'light', ThemeMode.light, false),
    ('ar', 'dark', ThemeMode.dark, true),
  ]) {
    final (lang, theme, mode, readingMode) = variant;
    testWidgets('reader-$lang-$theme', (tester) async {
      await shootScreen(
        tester,
        screen: ReaderPage(book: _FixtureBooks.sample, previewOnly: true),
        language: lang,
        mode: mode,
        name: 'joesph-reader-$lang-$theme-v2',
        type: readingMode
            ? (tester) async {
                await tester.tap(find.byIcon(Icons.dark_mode_outlined));
                await tester.pumpAndSettle();
              }
            : null,
      );
    });
  }
  for (final variant in const [
    ('ar', 'light', ThemeMode.light),
    ('en', 'dark', ThemeMode.dark),
  ]) {
    final (lang, theme, mode) = variant;
    testWidgets('prayer-$lang-$theme', (tester) async {
      await shoot(
        tester,
        section: AppSection.adhkar,
        language: lang,
        mode: mode,
        name: 'joesph-prayer-$lang-$theme-v2',
        type: (tester) async {
          await tester.tap(find.text(lang == 'ar' ? 'الصلاة' : 'Prayer').first);
          // The prayer screen counts down to the next prayer, so it never
          // settles: pump a fixed number of frames instead of waiting.
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          await tester.drag(
            find.byType(Scrollable).last,
            const Offset(0, -900),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
        },
      );
    });
  }
}
