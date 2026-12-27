import 'package:http/http.dart' as http;

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../core/assistant/assistant_key_store.dart';
import '../core/brand/brand.dart';
import '../core/format/dates.dart';
import '../core/notifications/reminder_scheduler.dart';
import '../data/db/app_database.dart';
import '../data/repositories/drift_account_repository.dart';
import '../data/repositories/drift_budget_alert_repository.dart';
import '../data/repositories/drift_budget_repository.dart';
import '../data/repositories/drift_category_repository.dart';
import '../data/repositories/drift_event_repository.dart';
import '../data/repositories/drift_note_repository.dart';
import '../data/repositories/drift_task_repository.dart';
import '../data/repositories/drift_settings_repository.dart';
import '../data/repositories/drift_transaction_repository.dart';
import '../data/repositories/drift_assistant_repository.dart';
import '../data/repositories/drift_finance_extras_repository.dart';
import '../data/repositories/drift_document_repository.dart';
import '../data/repositories/drift_qr_repository.dart';
import '../data/repositories/drift_media_repository.dart';
import '../data/repositories/drift_worship_repository.dart';
import '../domain/budget_engine.dart';
import '../domain/models/account.dart';
import '../domain/models/app_settings.dart';
import '../app/sections.dart';
import '../domain/calendar_view.dart';
import '../domain/models/budget.dart';
import '../domain/models/calendar_event.dart';
import '../domain/models/category.dart';
import '../domain/models/custom_dhikr.dart';
import '../domain/models/note.dart';
import '../domain/models/note_attachment.dart';
import '../domain/models/task_item.dart';
import '../domain/models/assistant.dart';
import '../domain/models/finance_extras.dart';
import '../domain/models/document_item.dart';
import '../domain/models/qr_scan.dart';
import '../domain/models/media_item.dart';
import '../domain/models/tasbeeh.dart';
import '../domain/finance/category_spend.dart';
import '../domain/finance/totals.dart';
import '../domain/models/txn.dart';
import '../domain/models/txn_attachment.dart';
import '../domain/repositories/account_repository.dart';
import '../domain/repositories/budget_alert_repository.dart';
import '../domain/repositories/budget_repository.dart';
import '../domain/repositories/category_repository.dart';
import '../domain/repositories/event_repository.dart';
import '../domain/repositories/note_repository.dart';
import '../domain/repositories/task_repository.dart';
import '../domain/repositories/settings_repository.dart';
import '../domain/repositories/transaction_repository.dart';
import '../domain/repositories/assistant_repository.dart';
import '../domain/repositories/finance_extras_repository.dart';
import '../data/repositories/drift_book_repository.dart';
import '../domain/models/book.dart';
import '../domain/repositories/book_repository.dart';
import '../domain/repositories/document_repository.dart';
import '../domain/repositories/qr_repository.dart';
import '../domain/repositories/media_repository.dart';
import '../domain/repositories/worship_repository.dart';
import '../domain/repositories/habit_repository.dart';
import '../domain/models/habit.dart';
import '../data/repositories/drift_habit_repository.dart';
import '../domain/repositories/medication_repository.dart';
import '../domain/models/medication.dart';
import '../data/repositories/drift_medication_repository.dart';
import '../data/backup/backup_service.dart';
import '../domain/repositories/audit_repository.dart';
import '../data/repositories/drift_audit_repository.dart';
import '../core/dashboard/dashboard_layout_store.dart';
import '../domain/models/dashboard_layout.dart';
import '../core/location/device_location.dart';
import '../core/prayer/prayer_location.dart';

/// The local database. Overridden in tests with an in-memory database.
final auditRepositoryProvider = Provider<AuditRepository>(
  (ref) => DriftAuditRepository(ref.watch(databaseProvider)),
);

final auditEntriesProvider = StreamProvider<List<AuditEntry>>(
  (ref) => ref.watch(auditRepositoryProvider).watchRecent(),
);

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(ref.watch(databaseProvider)),
);

/// Shown in About and written into every backup's manifest.
final appVersionProvider = Provider<String>((ref) => Brand.appVersion);

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.file();
  ref.onDispose(db.close);
  return db;
});

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => DriftAccountRepository(ref.watch(databaseProvider)),
);

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => DriftCategoryRepository(ref.watch(databaseProvider)),
);

final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => DriftTransactionRepository(ref.watch(databaseProvider)),
);

final budgetRepositoryProvider = Provider<BudgetRepository>(
  (ref) => DriftBudgetRepository(ref.watch(databaseProvider)),
);

final noteRepositoryProvider = Provider<NoteRepository>(
  (ref) => DriftNoteRepository(ref.watch(databaseProvider)),
);

final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => DriftTaskRepository(ref.watch(databaseProvider)),
);

final eventRepositoryProvider = Provider<EventRepository>(
  (ref) => DriftEventRepository(ref.watch(databaseProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => DriftSettingsRepository(ref.watch(databaseProvider)),
);

final settingsProvider = StreamProvider<AppSettings>(
  (ref) => ref.watch(settingsRepositoryProvider).watch(),
);

/// The device's own location service. Overridden in tests, which is how every
/// refusal state is exercised without a device.
final locationServiceProvider = Provider<LocationService>(
  (ref) => const DeviceLocationService(),
);

/// The name lookup that turns a point into a city name. Best effort by design:
/// when it has nothing to say the coordinates still drive the calculation.
final placeNamerProvider = Provider<PlaceNamer>(
  (ref) => const DevicePlaceNamer(),
);

final prayerLocationReaderProvider = Provider<PrayerLocationReader>(
  (ref) => PrayerLocationReader(
    service: ref.watch(locationServiceProvider),
    namer: ref.watch(placeNamerProvider),
  ),
);

/// Overridden in tests so dates are deterministic.
final todayProvider = Provider<DateTime>((ref) => DateTime.now());

/// Which section the shell is showing. Kept in a provider rather than in the
/// shell's own state so the lock screen, which replaces the shell while it is
/// up, cannot throw the user back to the dashboard when it unlocks.
class AppSectionNotifier extends Notifier<AppSection> {
  @override
  AppSection build() => AppSection.home;

  void set(AppSection section) => state = section;
}

final appSectionProvider = NotifierProvider<AppSectionNotifier, AppSection>(
  AppSectionNotifier.new,
);

/// The month the money screens are showing.
///
/// It starts on the current month and can be moved back: a screen that can
/// only ever show this month cannot answer "how much did I spend in
/// November", which is a question a finance app exists to answer.
class MonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => Dates.startOfMonth(ref.watch(todayProvider));

  /// Moves by whole months, keeping the day at the first of the month so a
  /// 31st never lands on a month that has no 31st.
  void shift(int months) {
    final base = state;
    state = DateTime(base.year, base.month + months);
  }

  void select(DateTime month) => state = DateTime(month.year, month.month);

  void reset() => state = Dates.startOfMonth(ref.read(todayProvider));
}

final monthProvider = NotifierProvider<MonthNotifier, DateTime>(
  MonthNotifier.new,
);

final currentPeriodKeyProvider = Provider<String>(
  (ref) => Dates.periodKey(ref.watch(monthProvider)),
);

final currencyProvider = Provider<String>(
  (ref) => ref.watch(settingsProvider).value?.currency ?? 'EGP',
);

final accountBalancesProvider = StreamProvider<List<AccountBalance>>(
  (ref) => ref.watch(accountRepositoryProvider).watchBalances(),
);

final accountsProvider = StreamProvider<List<Account>>(
  (ref) => ref.watch(accountRepositoryProvider).watchAccounts(),
);

final categoriesProvider = StreamProvider<List<Category>>(
  (ref) => ref.watch(categoryRepositoryProvider).watchCategories(),
);

final categoriesByIdProvider = Provider<Map<String, Category>>((ref) {
  final list = ref.watch(categoriesProvider).value ?? const <Category>[];
  return {for (final category in list) category.id: category};
});

final monthTransactionsProvider = StreamProvider<List<Txn>>(
  (ref) => ref
      .watch(transactionRepositoryProvider)
      .watchMonth(ref.watch(monthProvider)),
);

/// Transactions of any month, keyed by period ("2026-12"), for the month
/// stepper in the transactions tab.
final monthTransactionsByPeriodProvider =
    StreamProvider.family<List<Txn>, String>((ref, periodKey) {
      final month = Dates.parsePeriodKey(periodKey);
      if (month == null) {
        // Silently showing the current month under another month's label is
        // worse than saying the period cannot be read.
        return Stream<List<Txn>>.error(
          ArgumentError('Not a period key: $periodKey'),
        );
      }
      return ref.watch(transactionRepositoryProvider).watchMonth(month);
    });

final recentTransactionsProvider = StreamProvider<List<Txn>>(
  (ref) => ref.watch(transactionRepositoryProvider).watchRecent(limit: 6),
);

final trendProvider = StreamProvider<List<MonthlyTotals>>(
  (ref) => ref
      .watch(transactionRepositoryProvider)
      .watchTrend(endMonth: ref.watch(monthProvider)),
);

/// Every split line, grouped by the transaction it belongs to. Small: only the
/// transactions the user chose to split have lines.
final splitsByTxnProvider = Provider<Map<String, List<TxnSplit>>>((ref) {
  final splits = ref.watch(splitsProvider).value ?? const <TxnSplit>[];
  final grouped = <String, List<TxnSplit>>{};
  for (final split in splits) {
    (grouped[split.txnId] ??= <TxnSplit>[]).add(split);
  }
  return grouped;
});

final splitsProvider = StreamProvider<List<TxnSplit>>(
  (ref) => ref.watch(financeExtrasRepositoryProvider).watchSplits(),
);

/// Where this month's money went, by category. A split transaction is counted
/// by its lines; [spendBreakdown] is the only place that rule lives, and the
/// budget engine reads the same function.
final categorySpendProvider = Provider<List<CategorySpend>>((ref) {
  final transactions =
      ref.watch(monthTransactionsProvider).value ?? const <Txn>[];
  final breakdown = spendBreakdown(
    transactions,
    ref.watch(splitsByTxnProvider),
  );
  final categories = ref.watch(categoriesByIdProvider);
  final spend = [
    for (final entry in breakdown.byCategory.entries)
      CategorySpend(
        categoryId: entry.key,
        label: categories[entry.key]?.name ?? '',
        colorHex: categories[entry.key]?.colorHex ?? '#2857EC',
        totalMinor: entry.value,
      ),
    // Spending that has no category yet is still spending: it gets its own
    // slice instead of disappearing from the chart.
    if (breakdown.uncategorisedMinor > 0)
      CategorySpend(
        categoryId: '',
        label: '',
        colorHex: '#6B7A90',
        totalMinor: breakdown.uncategorisedMinor,
      ),
  ];
  spend.sort((a, b) => b.totalMinor.compareTo(a.totalMinor));
  return spend;
});

final budgetAlertRepositoryProvider = Provider<BudgetAlertRepository>(
  (ref) => DriftBudgetAlertRepository(ref.watch(databaseProvider)),
);

final budgetsProvider = StreamProvider<List<Budget>>(
  (ref) => ref
      .watch(budgetRepositoryProvider)
      .watchPeriod(ref.watch(currentPeriodKeyProvider)),
);

final budgetProgressProvider = Provider<List<BudgetProgress>>((ref) {
  final budgets = ref.watch(budgetsProvider).value ?? const <Budget>[];
  final transactions =
      ref.watch(monthTransactionsProvider).value ?? const <Txn>[];
  return BudgetEngine.progress(
    budgets: budgets,
    monthTransactions: transactions,
    categoriesById: ref.watch(categoriesByIdProvider),
    splitsByTxn: ref.watch(splitsByTxnProvider),
  );
});

/// Income and expense for the current month. The arithmetic itself lives in
/// the domain, so every screen reads the same rule.
final monthTotalsProvider = Provider<MonthTotals>(
  (ref) =>
      totalsOf(ref.watch(monthTransactionsProvider).value ?? const <Txn>[]),
);

/// What the user has, across the accounts still in use.
///
/// An archived account is one the user put away: its movements stay in the
/// record, but counting it here would show money in an account the app has
/// stopped offering. The archive action lived in a screen nothing reached
/// until now, so nothing ever wrote the flag and nothing had to read it.
final totalBalanceProvider = Provider<int>((ref) {
  final balances =
      ref.watch(accountBalancesProvider).value ?? const <AccountBalance>[];
  return balances
      .where((item) => !item.account.archived)
      .fold<int>(0, (sum, item) => sum + item.balanceMinor);
});

final overallBudgetProvider = Provider<BudgetProgress?>((ref) {
  for (final item in ref.watch(budgetProgressProvider)) {
    if (item.budget.isOverall) return item;
  }
  return null;
});

/// How long the splash screen holds before the shell appears.
/// The home screen arrangement, read once and written when the user changes it.
class DashboardLayoutNotifier extends AsyncNotifier<DashboardLayout> {
  @override
  Future<DashboardLayout> build() async {
    final store = await DashboardLayoutStore.open();
    return store.read();
  }

  Future<void> _save(DashboardLayout next) async {
    state = AsyncData(next);
    final store = await DashboardLayoutStore.open();
    await store.write(next);
  }

  Future<void> toggle(DashboardWidget card) async {
    final current = state.value ?? DashboardLayout.defaults;
    await _save(current.toggle(card));
  }

  Future<void> move(int from, int to) async {
    final current = state.value ?? DashboardLayout.defaults;
    await _save(current.move(from, to));
  }

  Future<void> reset() async => _save(DashboardLayout.defaults);
}

final dashboardLayoutProvider =
    AsyncNotifierProvider<DashboardLayoutNotifier, DashboardLayout>(
      DashboardLayoutNotifier.new,
    );

final splashDurationProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 1100),
);

/// Notes: which view, which folder and the search text.
class NotesQuery {
  const NotesQuery({
    this.view = NoteView.active,
    this.folderId,
    this.tag,
    this.search = '',
    this.grid = false,
  });

  final NoteView view;
  final String? folderId;
  final String? tag;
  final String search;

  /// Grid of cards or a list of rows. The user's own choice, kept with the
  /// rest of the notes query so it survives a trip to another tab.
  final bool grid;

  NotesQuery copyWith({
    NoteView? view,
    String? folderId,
    bool clearFolder = false,
    String? tag,
    bool clearTag = false,
    String? search,
    bool? grid,
  }) {
    return NotesQuery(
      view: view ?? this.view,
      folderId: clearFolder ? null : (folderId ?? this.folderId),
      tag: clearTag ? null : (tag ?? this.tag),
      search: search ?? this.search,
      grid: grid ?? this.grid,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is NotesQuery &&
      other.view == view &&
      other.folderId == folderId &&
      other.tag == tag &&
      other.search == search &&
      other.grid == grid;

  @override
  int get hashCode => Object.hash(view, folderId, tag, search, grid);
}

class NotesQueryNotifier extends Notifier<NotesQuery> {
  @override
  NotesQuery build() => const NotesQuery();

  void set(NotesQuery query) => state = query;
}

final notesQueryProvider = NotifierProvider<NotesQueryNotifier, NotesQuery>(
  NotesQueryNotifier.new,
);

final notesProvider = StreamProvider<List<Note>>((ref) {
  final query = ref.watch(notesQueryProvider);
  return ref
      .watch(noteRepositoryProvider)
      .watch(
        view: query.view,
        folderId: query.folderId,
        query: query.search,
        tag: query.tag,
      );
});

final foldersProvider = StreamProvider<List<Folder>>(
  (ref) => ref.watch(noteRepositoryProvider).watchFolders(),
);

/// The adhkar the user added themselves.
final customDhikrProvider = StreamProvider<List<CustomDhikr>>(
  (ref) => ref.watch(worshipRepositoryProvider).watchCustomDhikr(),
);

/// The dhikr counters on the tasbeeh, in the order they were added.
final tasbeehCountersProvider = StreamProvider<List<TasbeehCounter>>(
  (ref) => ref.watch(worshipRepositoryProvider).watchCounters(),
);

/// Which counter the user is counting. Kept in memory: the first counter is
/// the one they see when they open the screen.
class SelectedCounterNotifier extends Notifier<String?> {
  @override
  String? build() {
    final counters = ref.watch(tasbeehCountersProvider).value ?? const [];
    if (counters.isEmpty) return null;
    // The counter the user chose last, as long as it still exists; otherwise
    // the first one, so the screen always has something to count.
    final chosen = ref.read(selectedCounterIdProvider);
    if (chosen != null && counters.any((c) => c.id == chosen)) return chosen;
    return counters.first.id;
  }

  void select(String? id) {
    ref.read(selectedCounterIdProvider.notifier).set(id);
    state = id;
  }
}

final selectedCounterProvider =
    NotifierProvider<SelectedCounterNotifier, String?>(
      SelectedCounterNotifier.new,
    );

/// The id the user picked, kept apart from the resolved counter so a rebuild
/// does not forget the choice.
class SelectedCounterId extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? id) => state = id;
}

final selectedCounterIdProvider = NotifierProvider<SelectedCounterId, String?>(
  SelectedCounterId.new,
);

final noteRemindersProvider = StreamProvider<List<Note>>(
  (ref) => ref.watch(noteRepositoryProvider).watchReminders(),
);

final noteTagsProvider = StreamProvider<List<String>>(
  (ref) => ref.watch(noteRepositoryProvider).watchTags(),
);

/// The files hung on one transaction, by transaction id.
final txnAttachmentsProvider =
    StreamProvider.family<List<TxnAttachment>, String>(
      (ref, txnId) =>
          ref.watch(transactionRepositoryProvider).watchAttachments(txnId),
    );

/// The tasks a note is tied to, by note id.
final noteTaskIdsProvider = StreamProvider.family<List<String>, String>(
  (ref, noteId) => ref.watch(noteRepositoryProvider).watchTaskIds(noteId),
);

/// The files hung on one note, by note id.
final noteAttachmentsProvider =
    StreamProvider.family<List<NoteAttachment>, String>(
      (ref, noteId) =>
          ref.watch(noteRepositoryProvider).watchAttachments(noteId),
    );

/// Tasks: which view and which project.
class TasksQuery {
  const TasksQuery({this.view = TaskView.today, this.projectId});

  final TaskView view;
  final String? projectId;

  TasksQuery copyWith({
    TaskView? view,
    String? projectId,
    bool clearProject = false,
  }) {
    return TasksQuery(
      view: view ?? this.view,
      projectId: clearProject ? null : (projectId ?? this.projectId),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TasksQuery && other.view == view && other.projectId == projectId;

  @override
  int get hashCode => Object.hash(view, projectId);
}

class TasksQueryNotifier extends Notifier<TasksQuery> {
  @override
  TasksQuery build() => const TasksQuery();

  void set(TasksQuery query) => state = query;
}

final tasksQueryProvider = NotifierProvider<TasksQueryNotifier, TasksQuery>(
  TasksQueryNotifier.new,
);

final tasksProvider = StreamProvider<List<TaskItem>>((ref) {
  final query = ref.watch(tasksQueryProvider);
  return ref
      .watch(taskRepositoryProvider)
      .watch(
        view: query.view,
        projectId: query.projectId,
        now: ref.watch(todayProvider),
      );
});

/// The board's tasks: every status, so the done column can fill.
final boardTasksProvider = StreamProvider<List<TaskItem>>(
  (ref) => ref.watch(taskRepositoryProvider).watchEverything(),
);

final projectsProvider = StreamProvider<List<Project>>(
  (ref) => ref.watch(taskRepositoryProvider).watchProjects(),
);

/// The month the calendar shows, and the day whose agenda is open.
class CalendarMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => Dates.startOfMonth(ref.watch(todayProvider));

  void set(DateTime month) => state = Dates.startOfMonth(month);
}

final calendarMonthProvider = NotifierProvider<CalendarMonthNotifier, DateTime>(
  CalendarMonthNotifier.new,
);

class SelectedDayNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => Dates.startOfDay(ref.watch(todayProvider));

  void set(DateTime day) => state = Dates.startOfDay(day);
}

final selectedDayProvider = NotifierProvider<SelectedDayNotifier, DateTime>(
  SelectedDayNotifier.new,
);

/// What the calendar shows for the month: the events the user entered, and the
/// reminders that belong to other sections.
///
/// The owner's rule is that every reminder in the app shows in the app's
/// calendar on its own date and time, with one source of truth. A task is not
/// copied into the events table: it is projected here, from the task itself, so
/// editing or deleting the task moves or removes its row with nothing to keep
/// in step, and nothing is ever listed twice.
final monthEventsProvider = StreamProvider<List<CalendarEvent>>((ref) {
  final month = ref.watch(calendarMonthProvider);
  final end = DateTime(month.year, month.month + 1);
  final tasks = ref.watch(boardTasksProvider).value ?? const <TaskItem>[];
  final notes = ref.watch(noteRemindersProvider).value ?? const <Note>[];
  return ref
      .watch(eventRepositoryProvider)
      .watchRange(month, end)
      .map(
        (events) =>
            mergeCalendarReminders(events, tasks, month, end, notes: notes),
      );
});

/// The events plus one row per open task due inside the range, in time order.
///
/// A task row carries the task's own id behind `task:`, so a screen that opens
/// a row can tell where it came from instead of looking for an event that does
/// not exist.
List<CalendarEvent> mergeCalendarReminders(
  List<CalendarEvent> events,
  List<TaskItem> tasks,
  DateTime from,
  DateTime to, {
  List<Note> notes = const <Note>[],
}) {
  return <CalendarEvent>[
    ...events,
    for (final note in notes)
      if (note.reminderAt != null)
        if (!note.reminderAt!.isBefore(from) && note.reminderAt!.isBefore(to))
          CalendarEvent(
            id: '$noteReminderPrefix${note.id}',
            title: note.title.trim().isEmpty ? note.preview : note.title,
            startsAt: note.reminderAt!,
            endsAt: note.reminderAt!.add(const Duration(minutes: 30)),
            createdAt: note.reminderAt!,
            updatedAt: note.reminderAt!,
          ),
    for (final task in tasks)
      if (!task.isDone && task.dueAt != null)
        if (!task.dueAt!.isBefore(from) && task.dueAt!.isBefore(to))
          CalendarEvent(
            id: '$taskReminderPrefix${task.id}',
            title: task.title,
            startsAt: task.dueAt!,
            endsAt: task.dueAt!.add(const Duration(minutes: 30)),
            createdAt: task.dueAt!,
            updatedAt: task.dueAt!,
          ),
  ]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
}

/// The mark a calendar row carries when it came from a task rather than from
/// an event the user entered.
const String taskReminderPrefix = 'task:';

/// The same mark, for a note that carries a reminder.
const String noteReminderPrefix = 'note:';

class CalendarViewNotifier extends Notifier<CalendarViewMode> {
  @override
  CalendarViewMode build() => CalendarViewMode.month;

  void set(CalendarViewMode mode) => state = mode;
}

final calendarViewProvider =
    NotifierProvider<CalendarViewNotifier, CalendarViewMode>(
      CalendarViewNotifier.new,
    );

/// Events for whatever the calendar is showing right now: one day, one week,
/// one month or one year.
/// Today's events for the home card, on its own so the card keeps showing
/// today whatever month the calendar screen is browsing.
final todayEventsProvider = StreamProvider<List<CalendarEvent>>((ref) {
  final today = ref.watch(todayProvider);
  final start = DateTime(today.year, today.month, today.day);
  return ref
      .watch(eventRepositoryProvider)
      .watchRange(start, start.add(const Duration(days: 1)));
});

final calendarRangeEventsProvider = StreamProvider<List<CalendarEvent>>((ref) {
  final month = ref.watch(calendarMonthProvider);
  final selected = ref.watch(selectedDayProvider);
  final mode = ref.watch(calendarViewProvider);
  final (start, end) = mode.rangeFor(selected: selected, month: month);
  return ref.watch(eventRepositoryProvider).watchRange(start, end);
});

// ---------------------------------------------------------------------------
// Adhkar and tasbeeh
// ---------------------------------------------------------------------------

final worshipRepositoryProvider = Provider<WorshipRepository>(
  (ref) => DriftWorshipRepository(ref.watch(databaseProvider)),
);

/// How many times each dhikr was said today.
final adhkarDayProvider = StreamProvider<Map<String, int>>(
  (ref) =>
      ref.watch(worshipRepositoryProvider).watchDay(ref.watch(todayProvider)),
);

final adhkarFavouritesProvider = StreamProvider<Set<String>>(
  (ref) => ref.watch(worshipRepositoryProvider).watchFavourites(),
);

final tasbeehProvider = StreamProvider<TasbeehState>(
  (ref) => ref.watch(worshipRepositoryProvider).watchTasbeeh(),
);

final tasbeehSessionsProvider = StreamProvider<List<TasbeehSession>>(
  (ref) => ref.watch(worshipRepositoryProvider).watchSessions(),
);

// ---------------------------------------------------------------------------
// Media library
// ---------------------------------------------------------------------------

final mediaRepositoryProvider = Provider<MediaRepository>(
  (ref) => DriftMediaRepository(ref.watch(databaseProvider)),
);

final mediaItemsProvider = StreamProvider<List<MediaItem>>(
  (ref) => ref.watch(mediaRepositoryProvider).watch(),
);

// ---------------------------------------------------------------------------
// Documents
// ---------------------------------------------------------------------------

/// Where the app writes exported files. A provider so the failure path can be
/// tested: a device with no documents folder has to say so, and a test cannot
/// take that folder away any other way.
final documentsDirectoryProvider = Provider<Future<Directory> Function()>(
  (ref) => getApplicationDocumentsDirectory,
);

final documentRepositoryProvider = Provider<DocumentRepository>(
  (ref) => DriftDocumentRepository(ref.watch(databaseProvider)),
);

final documentsProvider = StreamProvider<List<DocumentItem>>(
  (ref) => ref.watch(documentRepositoryProvider).watch(),
);

// ---------------------------------------------------------------------------
// Reading
// ---------------------------------------------------------------------------

/// The library holds no books until a catalog link exists. Nothing is bundled
/// and nothing is invented, so the screen can honestly say it is empty.
final bookRepositoryProvider = Provider<BookRepository>(
  (ref) => DriftBookRepository(ref.watch(databaseProvider)),
);

final booksProvider = StreamProvider<List<Book>>(
  (ref) => ref.watch(bookRepositoryProvider).watch(),
);

// ---------------------------------------------------------------------------
// QR
// ---------------------------------------------------------------------------

final qrRepositoryProvider = Provider<QrRepository>(
  (ref) => DriftQrRepository(ref.watch(databaseProvider)),
);

final qrHistoryProvider = StreamProvider<List<QrScan>>(
  (ref) => ref.watch(qrRepositoryProvider).watch(),
);

// ---------------------------------------------------------------------------
// Assistant
// ---------------------------------------------------------------------------

/// The client the assistant talks through. A test swaps it for one that
/// records the request, so the assertion is on the bytes that leave the app.
final httpClientProvider = Provider<http.Client>((ref) => http.Client());

final assistantKeyStoreProvider = Provider<AssistantKeyStore>(
  (ref) => const SecureAssistantKeyStore(),
);

final assistantRepositoryProvider = Provider<AssistantRepository>(
  (ref) => DriftAssistantRepository(
    ref.watch(databaseProvider),
    keyStore: ref.watch(assistantKeyStoreProvider),
  ),
);

final assistantMessagesProvider = StreamProvider<List<AssistantMessage>>(
  (ref) => ref.watch(assistantRepositoryProvider).watchMessages(),
);

final assistantConfigProvider = StreamProvider<AssistantConfig>(
  (ref) => ref.watch(assistantRepositoryProvider).watchConfig(),
);

// ---------------------------------------------------------------------------
// Finance extras: debts, savings goals, recurring rules, splits, net worth
// ---------------------------------------------------------------------------

final financeExtrasRepositoryProvider = Provider<FinanceExtrasRepository>(
  (ref) => DriftFinanceExtrasRepository(ref.watch(databaseProvider)),
);

final debtsProvider = StreamProvider<List<Debt>>(
  (ref) => ref.watch(financeExtrasRepositoryProvider).watchDebts(),
);

final savingsGoalsProvider = StreamProvider<List<SavingsGoal>>(
  (ref) => ref.watch(financeExtrasRepositoryProvider).watchGoals(),
);

final recurringRulesProvider = StreamProvider<List<RecurringRule>>(
  (ref) => ref.watch(financeExtrasRepositoryProvider).watchRecurring(),
);

/// Net worth derived from the streams the rest of the app already watches, so
/// the card updates the moment an account, a debt or a goal changes. A one-shot
/// future was the reason the card sat at zero while the balance was not.
final netWorthProvider = Provider<NetWorth>((ref) {
  final balances =
      ref.watch(accountBalancesProvider).value ?? const <AccountBalance>[];
  final debts = ref.watch(debtsProvider).value ?? const <Debt>[];
  final goals = ref.watch(savingsGoalsProvider).value ?? const <SavingsGoal>[];
  return computeNetWorth(balances: balances, debts: debts, goals: goals);
});

/// Habits and their daily log.
final habitRepositoryProvider = Provider<HabitRepository>(
  (ref) => DriftHabitRepository(ref.watch(databaseProvider)),
);

final habitsProvider = StreamProvider<List<Habit>>(
  (ref) => ref.watch(habitRepositoryProvider).watchHabits(),
);

final habitLogsProvider = StreamProvider<List<HabitLog>>(
  (ref) => ref.watch(habitRepositoryProvider).watchLogs(),
);

/// Streaks and the last four weeks, worked out once for the whole screen.
final habitSummariesProvider = Provider<List<HabitSummary>>((ref) {
  final habits = ref.watch(habitsProvider).value ?? const <Habit>[];
  final logs = ref.watch(habitLogsProvider).value ?? const <HabitLog>[];
  final now = ref.watch(todayProvider);
  final today = DateTime(now.year, now.month, now.day);
  final byHabit = <String, Set<String>>{};
  for (final log in logs) {
    if (!log.done) continue;
    byHabit.putIfAbsent(log.habitId, () => <String>{}).add(log.day);
  }
  String key(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  return [
    for (final habit in habits.where((h) => !h.archived))
      () {
        final days = byHabit[habit.id] ?? const <String>{};
        final doneToday = days.contains(key(today));
        var streak = 0;
        var cursor = doneToday
            ? today
            : today.subtract(const Duration(days: 1));
        while (days.contains(key(cursor))) {
          streak += 1;
          cursor = cursor.subtract(const Duration(days: 1));
        }
        var best = 0;
        var run = 0;
        final sorted = days.toList()..sort();
        DateTime? previous;
        for (final day in sorted) {
          final parsed = DateTime.parse(day);
          if (previous != null && parsed.difference(previous).inDays == 1) {
            run += 1;
          } else {
            run = 1;
          }
          if (run > best) best = run;
          previous = parsed;
        }
        final last28 = [
          for (var i = 27; i >= 0; i--)
            days.contains(key(today.subtract(Duration(days: i)))),
        ];
        return HabitSummary(
          habit: habit,
          doneToday: doneToday,
          streak: streak,
          bestStreak: best > streak ? best : streak,
          lastTwentyEightDays: last28,
        );
      }(),
  ];
});

/// Medication schedules and the doses recorded against them.
final medicationRepositoryProvider = Provider<MedicationRepository>(
  (ref) => DriftMedicationRepository(ref.watch(databaseProvider)),
);

/// The device's alarm calls, swappable so a test can make scheduling fail.
final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (ref) => const DeviceReminderScheduler(),
);

/// True when the last attempt to put the medicine alarms on the device failed.
/// A dose that will not ring is something the user has to be told, not a
/// failure to swallow: the medicine is saved either way, the alarm is not.
class MedicationReminderFailure extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final medicationReminderFailureProvider =
    NotifierProvider<MedicationReminderFailure, bool>(
      MedicationReminderFailure.new,
    );

final medicationsProvider = StreamProvider<List<Medication>>(
  (ref) => ref.watch(medicationRepositoryProvider).watchMedications(),
);

final medicationLogsProvider = StreamProvider<List<MedicationLog>>(
  (ref) => ref.watch(medicationRepositoryProvider).watchLogs(),
);

/// Today's doses and the last seven days' adherence for each medicine.
final medicationTodayProvider = Provider<List<MedicationToday>>((ref) {
  final medications =
      ref.watch(medicationsProvider).value ?? const <Medication>[];
  final logs =
      ref.watch(medicationLogsProvider).value ?? const <MedicationLog>[];
  final now = ref.watch(todayProvider);
  String key(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
  final todayKey = key(now);

  return [
    for (final medication in medications)
      () {
        final taken = <String>{};
        final skipped = <String>{};
        var expected = 0;
        var kept = 0;
        for (var back = 0; back < 7; back++) {
          final day = now.subtract(Duration(days: back));
          if (!medication.scheduledOn(day)) continue;
          expected += medication.times.length;
          final dayKey = key(day);
          for (final log in logs) {
            if (log.medicationId != medication.id || log.day != dayKey) {
              continue;
            }
            if (log.status == DoseStatus.taken) {
              kept += 1;
              if (dayKey == todayKey) taken.add(log.slot);
            } else if (log.status == DoseStatus.skipped && dayKey == todayKey) {
              skipped.add(log.slot);
            }
          }
        }
        return MedicationToday(
          medication: medication,
          taken: taken,
          skipped: skipped,
          adherencePercent: expected == 0
              ? 0
              : ((kept / expected) * 100).round(),
        );
      }(),
  ];
});
