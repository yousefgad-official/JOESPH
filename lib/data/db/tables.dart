import 'package:drift/drift.dart';

import '../../domain/models/account.dart';
import '../../domain/models/document_item.dart';
import '../../domain/models/media_item.dart';
import '../../domain/models/category.dart';
import '../../domain/models/task_item.dart';
import '../../domain/models/txn.dart';

/// Accounts. Money is stored in minor units (piastres) as integers.
@DataClassName('AccountRow')
class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get type => textEnum<AccountType>()();
  IntColumn get openingBalanceMinor => integer().withDefault(const Constant(0))();
  TextColumn get currency => text().withLength(min: 3, max: 3)();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('CategoryRow')
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get kind => textEnum<CategoryKind>()();
  TextColumn get colorHex => text().withDefault(const Constant('#2857EC'))();
  TextColumn get iconKey => text().withDefault(const Constant('wallet'))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('TxnRow')
@TableIndex(name: 'idx_txn_occurred_at', columns: {#occurredAt})
@TableIndex(name: 'idx_txn_account', columns: {#accountId})
@TableIndex(name: 'idx_txn_category', columns: {#categoryId})
class TxnEntries extends Table {
  TextColumn get id => text()();
  TextColumn get type => textEnum<TxnType>()();
  IntColumn get amountMinor => integer()();
  TextColumn get currency => text().withLength(min: 3, max: 3)();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get accountId => text().references(Accounts, #id)();
  TextColumn get categoryId =>
      text().nullable().references(Categories, #id)();
  TextColumn get transferAccountId =>
      text().nullable().references(Accounts, #id)();
  TextColumn get payee => text().nullable().withLength(max: 120)();
  TextColumn get note => text().nullable().withLength(max: 500)();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  String get tableName => 'transactions';

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('BudgetRow')
@TableIndex(name: 'idx_budget_period', columns: {#periodKey})
class Budgets extends Table {
  TextColumn get id => text()();
  TextColumn get periodKey => text().withLength(min: 7, max: 7)();
  TextColumn get categoryId =>
      text().nullable().references(Categories, #id)();
  IntColumn get limitMinor => integer()();
  TextColumn get currency => text().withLength(min: 3, max: 3)();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('SettingRow')
class SettingsEntries extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

// ---------------------------------------------------------------------------
// Phase 2: notes, tasks and calendar.
// ---------------------------------------------------------------------------

@DataClassName('FolderRow')
class Folders extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get parentId => text().nullable().references(Folders, #id)();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('NoteRow')
@TableIndex(name: 'idx_note_updated', columns: {#updatedAt})
@TableIndex(name: 'idx_note_deleted', columns: {#deletedAt})
class Notes extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get body => text().withDefault(const Constant(''))();
  /// A PIN the user put on this note, stored as a salted hash. Both columns
  /// are set together or not at all.
  TextColumn get lockHash => text().nullable()();
  TextColumn get lockSalt => text().nullable()();
  /// When the note should remind the user. It is projected into the app's
  /// calendar rather than copied there, so there is one source of truth.
  DateTimeColumn get reminderAt => dateTime().nullable()();
  /// A picture the user chose as the note's cover, kept in the app's files.
  TextColumn get coverPath => text().nullable()();
  /// The note's own colour, as a hex string. Empty means the page's own.
  TextColumn get colorHex => text().nullable()();
  /// The rich text, as a Quill delta in JSON. [body] stays the plain text of
  /// the same note, so search, previews and the spreadsheet export keep
  /// working on words and never on markup.
  TextColumn get bodyDelta => text().nullable()();
  TextColumn get folderId => text().nullable().references(Folders, #id)();
  BoolColumn get pinned => boolean().withDefault(const Constant(false))();
  BoolColumn get favorite => boolean().withDefault(const Constant(false))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// A dhikr the user added themselves, with the virtue they wrote beside it.
@DataClassName('CustomAdhkarRow')
class CustomAdhkar extends Table {
  TextColumn get id => text()();
  // Named body, not text: a column called text shadows the builder that makes
  // text columns, and the generator cannot read the table.
  TextColumn get body => text()();
  /// What the user wrote about its virtue or where it came from, if anything.
  TextColumn get source => text().nullable()();
  /// The count the user wants to reach, when they set one.
  IntColumn get target => integer().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One dhikr on the tasbeeh: its words, the target the user chose for it, and
/// how far they have counted. The user picks which one they are counting.
@DataClassName('TasbeehCounterRow')
@TableIndex(name: 'idx_tasbeeh_counter_dhikr', columns: {#dhikrId})
class TasbeehCounters extends Table {
  TextColumn get id => text()();
  /// The dhikr this counter counts: a shipped one by its id, or one the user
  /// added, whose words are copied into [text] so the counter still works if
  /// the dhikr is deleted.
  TextColumn get dhikrId => text().nullable()();
  TextColumn get body => text()();
  IntColumn get target => integer().nullable()();
  IntColumn get count => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One earlier state of a note, kept so a change can be undone.
@DataClassName('NoteVersionRow')
@TableIndex(name: 'idx_note_version_note', columns: {#noteId})
class NoteVersions extends Table {
  TextColumn get id => text()();
  TextColumn get noteId => text().references(Notes, #id)();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get body => text().withDefault(const Constant(''))();
  TextColumn get bodyDelta => text().nullable()();
  DateTimeColumn get savedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('TagRow')
class Tags extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 40)();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('NoteTagRow')
class NoteTags extends Table {
  TextColumn get noteId => text().references(Notes, #id)();
  TextColumn get tagId => text().references(Tags, #id)();

  @override
  Set<Column<Object>> get primaryKey => {noteId, tagId};
}

@DataClassName('ProjectRow')
class Projects extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get colorHex => text().withDefault(const Constant('#2857EC'))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('TaskRow')
@TableIndex(name: 'idx_task_due', columns: {#dueAt})
@TableIndex(name: 'idx_task_status', columns: {#status})
class TaskEntries extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  TextColumn get notes => text().nullable()();
  TextColumn get projectId => text().nullable().references(Projects, #id)();
  TextColumn get parentId => text().nullable().references(TaskEntries, #id)();
  TextColumn get priority => textEnum<TaskPriority>()();
  TextColumn get status => textEnum<TaskStatus>()();
  DateTimeColumn get dueAt => dateTime().nullable()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  String get tableName => 'tasks';

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('EventRow')
@TableIndex(name: 'idx_event_start', columns: {#startsAt})
class Events extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  TextColumn get notes => text().nullable()();
  TextColumn get location => text().nullable()();
  DateTimeColumn get startsAt => dateTime()();
  DateTimeColumn get endsAt => dateTime()();
  BoolColumn get allDay => boolean().withDefault(const Constant(false))();
  IntColumn get reminderMinutesBefore => integer().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// How many times each dhikr was said on a given day, keyed by the day string so
/// the daily routine resets without any background job.
@DataClassName('AdhkarProgressRow')
class AdhkarProgress extends Table {
  TextColumn get dhikrId => text()();
  TextColumn get day => text().withLength(min: 10, max: 10)();
  IntColumn get count => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {dhikrId, day};
}

@DataClassName('AdhkarFavouriteRow')
class AdhkarFavourites extends Table {
  TextColumn get dhikrId => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {dhikrId};
}

/// The tasbeeh counter. One row, so the counter survives a restart.
@DataClassName('TasbeehStateRow')
class TasbeehStates extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  IntColumn get target => integer().withDefault(const Constant(33))();
  IntColumn get count => integer().withDefault(const Constant(0))();
  IntColumn get lifetime => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('TasbeehSessionRow')
class TasbeehSessions extends Table {
  TextColumn get id => text()();
  IntColumn get target => integer()();
  IntColumn get count => integer()();
  DateTimeColumn get finishedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// A local audio or video file the user added. The app never copies the file;
/// it stores the path and how far the user got, so playback resumes where it
/// stopped.
@DataClassName('MediaItemRow')
class MediaItems extends Table {
  TextColumn get id => text()();
  TextColumn get path => text()();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  TextColumn get kind => textEnum<MediaKind>()();
  IntColumn get durationMs => integer().withDefault(const Constant(0))();
  IntColumn get positionMs => integer().withDefault(const Constant(0))();
  IntColumn get speedPermille => integer().withDefault(const Constant(1000))();
  BoolColumn get favourite => boolean().withDefault(const Constant(false))();
  IntColumn get playedCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get addedAt => dateTime()();
  DateTimeColumn get lastPlayedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// A document the user added from their device. Like media, only the path is
/// stored; the file stays where the user keeps it.
@DataClassName('DocumentRow')
class Documents extends Table {
  TextColumn get id => text()();
  TextColumn get path => text()();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  TextColumn get kind => textEnum<DocumentKind>()();
  IntColumn get sizeBytes => integer().withDefault(const Constant(0))();
  BoolColumn get favourite => boolean().withDefault(const Constant(false))();
  DateTimeColumn get addedAt => dateTime()();
  DateTimeColumn get openedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One code the user scanned or typed in. Kept locally so a code can be found
/// again without rescanning it.
@DataClassName('QrScanRow')
class QrScans extends Table {
  TextColumn get id => text()();
  TextColumn get payload => text()();
  TextColumn get format => text().withDefault(const Constant('qr'))();
  DateTimeColumn get scannedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One turn of the assistant conversation. Kept locally so the chat survives a
/// restart.
@DataClassName('AssistantMessageRow')
class AssistantMessages extends Table {
  TextColumn get id => text()();
  TextColumn get role => text()();
  TextColumn get content => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// The provider the user configured. Empty strings mean "not configured yet".
@DataClassName('AssistantConfigRow')
class AssistantConfigs extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get baseUrl => text().withDefault(const Constant(''))();
  TextColumn get model => text().withDefault(const Constant(''))();
  TextColumn get apiKey => text().withDefault(const Constant(''))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// A debt or a loan the user is tracking. The app never judges it; it only
/// records what is owed, in which direction, and when it is due.
@DataClassName('DebtRow')
class Debts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get counterparty => text().nullable().withLength(max: 120)();
  IntColumn get amountMinor => integer()();
  TextColumn get currency => text().withLength(min: 3, max: 3)();
  /// "owedByMe" when the user owes it, "owedToMe" when it is owed to them.
  TextColumn get direction => text()();
  DateTimeColumn get dueDate => dateTime().nullable()();
  BoolColumn get settled => boolean().withDefault(const Constant(false))();
  TextColumn get note => text().nullable().withLength(max: 500)();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// A savings goal with a target and what has been put aside so far.
@DataClassName('SavingsGoalRow')
class SavingsGoals extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  IntColumn get targetMinor => integer()();
  IntColumn get savedMinor => integer().withDefault(const Constant(0))();
  TextColumn get currency => text().withLength(min: 3, max: 3)();
  DateTimeColumn get targetDate => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// A rule that records a transaction again on a schedule.
@DataClassName('RecurringRuleRow')
class RecurringRules extends Table {
  TextColumn get id => text()();
  TextColumn get type => textEnum<TxnType>()();
  IntColumn get amountMinor => integer()();
  TextColumn get currency => text().withLength(min: 3, max: 3)();
  TextColumn get accountId => text().references(Accounts, #id)();
  TextColumn get categoryId => text().nullable().references(Categories, #id)();
  TextColumn get payee => text().nullable().withLength(max: 120)();
  /// weekly, monthly or yearly.
  TextColumn get frequency => text()();
  DateTimeColumn get nextRunAt => dateTime()();
  /// The day of the month the user picked. Kept, because the date itself gets
  /// clamped in a short month and would otherwise slide for good.
  IntColumn get dueDay => integer().nullable()();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One line of a split transaction: how much of it belongs to a category.
@DataClassName('TxnSplitRow')
@TableIndex(name: 'idx_split_txn', columns: {#txnId})
class TxnSplits extends Table {
  TextColumn get id => text()();
  TextColumn get txnId => text().references(TxnEntries, #id)();
  TextColumn get categoryId => text().references(Categories, #id)();
  IntColumn get amountMinor => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

// ---------------------------------------------------------------------------
// Habits and their daily log.
// ---------------------------------------------------------------------------

/// A habit the user wants to keep, and the days it is expected.
@DataClassName('HabitRow')
class Habits extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  /// Seven characters, Monday first: '1' means the habit is expected that day.
  TextColumn get schedule => text().withLength(min: 7, max: 7)();
  IntColumn get reminderMinutes => integer().nullable()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One day of one habit: kept or not.
@DataClassName('HabitLogRow')
@TableIndex(name: 'idx_habit_log_habit', columns: {#habitId})
@TableIndex(name: 'idx_habit_log_day', columns: {#day})
class HabitLogs extends Table {
  TextColumn get id => text()();
  TextColumn get habitId => text().references(Habits, #id)();
  /// 'yyyy-mm-dd' in the user's local day.
  TextColumn get day => text().withLength(min: 10, max: 10)();
  BoolColumn get done => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

// ---------------------------------------------------------------------------
// Medication schedules and dose logs. A reminder tool only: the app never
// suggests a dose or a change to one.
// ---------------------------------------------------------------------------

/// A medicine the user takes, and when.
@DataClassName('MedicationRow')
class Medications extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  /// What one dose is, in the user's own words: "قرص", "5 مل".
  TextColumn get dose => text().nullable().withLength(max: 120)();
  /// Times of day as 24h 'HH:mm', comma separated.
  TextColumn get times => text()();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime().nullable()();
  /// How many doses are left, when the user keeps count.
  IntColumn get stockCount => integer().nullable()();
  /// Warn when the stock falls to this many doses.
  IntColumn get refillAt => integer().nullable()();
  TextColumn get notes => text().nullable()();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One dose: taken, skipped or snoozed.
@DataClassName('MedicationLogRow')
@TableIndex(name: 'idx_med_log_med', columns: {#medicationId})
@TableIndex(name: 'idx_med_log_day', columns: {#day})
class MedicationLogs extends Table {
  TextColumn get id => text()();
  TextColumn get medicationId => text().references(Medications, #id)();
  /// 'yyyy-mm-dd' in the user's local day.
  TextColumn get day => text().withLength(min: 10, max: 10)();
  /// The scheduled time this log belongs to, 'HH:mm'.
  TextColumn get slot => text().withLength(min: 5, max: 5)();
  /// taken, skipped or snoozed.
  TextColumn get status => text()();
  DateTimeColumn get recordedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

// ---------------------------------------------------------------------------
// Audit log: what changed, when, so the user can see it rather than trust it.
// ---------------------------------------------------------------------------

/// One recorded change. Kept small on purpose: a kind, a short detail and a
/// timestamp. No amounts of money are duplicated here.
@DataClassName('AuditRow')
class AuditEntries extends Table {
  TextColumn get id => text()();
  DateTimeColumn get at => dateTime()();
  /// A stable machine kind such as txn.create, backup.restore, lock.set.
  TextColumn get kind => text().withLength(max: 60)();
  /// A short human detail, already localised by the caller.
  TextColumn get detail => text().withLength(max: 200)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One book the user added from their own device.
///
/// The file is the user's: the row keeps where it is and what is known about
/// it, and nothing is copied into the app or uploaded anywhere.
@DataClassName('BookRow')
class Books extends Table {
  TextColumn get id => text()();
  TextColumn get path => text()();
  TextColumn get title => text().withLength(min: 1, max: 300)();
  TextColumn get author => text().withDefault(const Constant(''))();
  IntColumn get pages => integer().withDefault(const Constant(0))();
  IntColumn get sizeBytes => integer().withDefault(const Constant(0))();
  IntColumn get lastPage => integer().withDefault(const Constant(0))();
  BoolColumn get hasText => boolean().withDefault(const Constant(false))();
  TextColumn get coverPath => text().nullable()();
  DateTimeColumn get addedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One file hung on a note: an image the user added from the device.
///
/// The bytes stay in the app's own files directory and only the path is stored
/// here, so the database stays small and a backup can carry the row without
/// carrying megabytes.
@DataClassName('NoteAttachmentRow')
class NoteAttachments extends Table {
  TextColumn get id => text()();
  TextColumn get noteId => text().references(Notes, #id)();
  TextColumn get path => text()();
  TextColumn get name => text().withDefault(const Constant(''))();
  DateTimeColumn get addedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One link between a note and a task. The spec asks for notes to be tied to
/// the work they belong to; the link is a row of its own so either side can be
/// listed from it.
@DataClassName('NoteTaskLinkRow')
class NoteTaskLinks extends Table {
  TextColumn get noteId => text().references(Notes, #id)();
  TextColumn get taskId => text().references(TaskEntries, #id)();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {noteId, taskId};
}

/// One file hung on a transaction: a receipt photo, an invoice, a PDF.
///
/// Same shape as a note's files: the bytes live in the app's own folder and the
/// row keeps the path, so the database stays small.
@DataClassName('TxnAttachmentRow')
class TxnAttachments extends Table {
  TextColumn get id => text()();
  TextColumn get txnId => text().references(TxnEntries, #id)();
  TextColumn get path => text()();
  TextColumn get name => text().withDefault(const Constant(''))();
  DateTimeColumn get addedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
