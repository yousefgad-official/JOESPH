import 'package:drift/drift.dart';

import '../../domain/models/account.dart';
import '../../domain/models/task_item.dart';
import '../../domain/models/txn.dart';
import '../db/app_database.dart';
import 'sheet_codec.dart';

/// One row the importer refused, with the reason the user can act on.
class SheetImportError {
  const SheetImportError({
    required this.sheet,
    required this.row,
    required this.message,
  });

  /// The sheet name, as the file writes it.
  final String sheet;

  /// The row number in the file, counting the header as row 1.
  final int row;
  final String message;
}

/// What an import will do, before it does it: how many rows land in each kind
/// of record, and every row that cannot.
class SheetImportPreview {
  const SheetImportPreview({required this.counts, required this.errors});

  final Map<String, int> counts;
  final List<SheetImportError> errors;

  int get totalRows => counts.values.fold(0, (sum, value) => sum + value);

  bool get hasErrors => errors.isNotEmpty;
}

/// The five record kinds the user's workbook carries, one sheet each.
///
/// The encrypted backup stays what it is: a byte-for-byte copy of the database
/// for putting an install back. This is the other thing people want from their
/// data, a file they can open in Excel, edit, and read back in.
class SheetBackup {
  SheetBackup(this._db);

  final AppDatabase _db;

  static const notes = 'notes';
  static const tasks = 'tasks';
  static const habits = 'habits';
  static const tasbeeh = 'tasbeeh';
  static const transactions = 'transactions';

  static const sheetOrder = [notes, tasks, habits, tasbeeh, transactions];

  /// The Arabic sheet names, so the tabs read like the app.
  static const sheetTitles = {
    notes: 'الملاحظات',
    tasks: 'المهام',
    habits: 'العادات',
    tasbeeh: 'التسابيح',
    transactions: 'المعاملات',
  };

  static const _columns = <String, List<_Column>>{
    notes: [
      _Column('id', 'المعرّف'),
      _Column('title', 'العنوان'),
      _Column('body', 'النص'),
      _Column('folder', 'المجلد'),
      _Column('pinned', 'مثبتة'),
      _Column('favorite', 'مفضلة'),
      _Column('archived', 'مؤرشفة'),
      _Column('created_at', 'تاريخ الإنشاء'),
      _Column('updated_at', 'آخر تعديل'),
    ],
    tasks: [
      _Column('id', 'المعرّف'),
      _Column('title', 'العنوان', required: true),
      _Column('notes', 'ملاحظات'),
      _Column('priority', 'الأولوية'),
      _Column('status', 'الحالة'),
      _Column('due_at', 'الاستحقاق'),
      _Column('completed_at', 'تاريخ الإنجاز'),
      _Column('created_at', 'تاريخ الإنشاء'),
    ],
    habits: [
      _Column('id', 'المعرّف'),
      _Column('name', 'الاسم', required: true),
      _Column('schedule', 'الأيام'),
      _Column('reminder_minutes', 'التذكير'),
      _Column('archived', 'مؤرشفة'),
      _Column('created_at', 'تاريخ الإنشاء'),
    ],
    tasbeeh: [
      _Column('id', 'المعرّف'),
      _Column('target', 'الهدف', required: true),
      _Column('count', 'العدد', required: true),
      _Column('finished_at', 'الوقت', required: true),
    ],
    transactions: [
      _Column('id', 'المعرّف'),
      _Column('type', 'النوع', required: true),
      _Column('amount', 'المبلغ', required: true),
      _Column('currency', 'العملة'),
      _Column('occurred_at', 'التاريخ', required: true),
      _Column('account', 'الحساب', required: true),
      _Column('category', 'التصنيف'),
      _Column('payee', 'الجهة'),
      _Column('note', 'ملاحظة'),
    ],
  };

  /// The workbook the backup screen hands the user.
  Future<List<SheetTable>> exportTables() async {
    final folderNames = {
      for (final folder in await _db.select(_db.folders).get())
        folder.id: folder.name,
    };
    final noteRows = await _db.select(_db.notes).get();
    final taskRows = await _db.select(_db.taskEntries).get();
    final habitRows = await _db.select(_db.habits).get();
    final sessionRows = await _db.select(_db.tasbeehSessions).get();
    final txnRows = await _db.select(_db.txnEntries).get();
    final accounts = {
      for (final account in await _db.select(_db.accounts).get())
        account.id: account.name,
    };
    final categories = {
      for (final category in await _db.select(_db.categories).get())
        category.id: category.name,
    };

    return [
      _table(notes, [
        for (final row in noteRows)
          {
            'id': row.id,
            'title': row.title,
            'body': row.body,
            'folder': folderNames[row.folderId] ?? '',
            'pinned': _flag(row.pinned),
            'favorite': _flag(row.favorite),
            'archived': _flag(row.archived),
            'created_at': _stamp(row.createdAt),
            'updated_at': _stamp(row.updatedAt),
          },
      ]),
      _table(tasks, [
        for (final row in taskRows)
          {
            'id': row.id,
            'title': row.title,
            'notes': row.notes ?? '',
            'priority': row.priority.name,
            'status': row.status.name,
            'due_at': row.dueAt == null ? '' : _stamp(row.dueAt!),
            'completed_at': row.completedAt == null
                ? ''
                : _stamp(row.completedAt!),
            'created_at': _stamp(row.createdAt),
          },
      ]),
      _table(habits, [
        for (final row in habitRows)
          {
            'id': row.id,
            'name': row.name,
            'schedule': row.schedule,
            'reminder_minutes': row.reminderMinutes?.toString() ?? '',
            'archived': _flag(row.archived),
            'created_at': _stamp(row.createdAt),
          },
      ]),
      _table(tasbeeh, [
        for (final row in sessionRows)
          {
            'id': row.id,
            'target': row.target.toString(),
            'count': row.count.toString(),
            'finished_at': _stamp(row.finishedAt),
          },
      ]),
      _table(transactions, [
        for (final row in txnRows)
          {
            'id': row.id,
            'type': row.type.name,
            'amount': _money(row.amountMinor),
            'currency': row.currency,
            'occurred_at': _stamp(row.occurredAt),
            'account': accounts[row.accountId] ?? '',
            'category': categories[row.categoryId] ?? '',
            'payee': row.payee ?? '',
            'note': row.note ?? '',
          },
      ]),
    ];
  }

  /// Reads a workbook or a csv back: what will land, and what will not.
  ///
  /// A csv holds one kind of record, so it is taken as notes unless its header
  /// says otherwise.
  Future<SheetImportPreview> inspect(List<SheetTable> tables) async {
    final counts = <String, int>{};
    final errors = <SheetImportError>[];
    for (final table in tables) {
      final kind = _kindOf(table);
      if (kind == null) continue;
      final rows = _readRows(kind, table, errors);
      counts[kind] = rows.length;
    }
    return SheetImportPreview(counts: counts, errors: errors);
  }

  /// Writes what [inspect] accepted. Ids already in the database are updated,
  /// not duplicated, so importing the same file twice changes nothing.
  Future<void> apply(List<SheetTable> tables) async {
    final errors = <SheetImportError>[];
    final parsed = <String, List<Map<String, String>>>{};
    for (final table in tables) {
      final kind = _kindOf(table);
      if (kind == null) continue;
      parsed[kind] = _readRows(kind, table, errors);
    }
    await _db.transaction(() async {
      for (final entry in parsed.entries) {
        switch (entry.key) {
          case notes:
            for (final row in entry.value) {
              await _db
                  .into(_db.notes)
                  .insertOnConflictUpdate(
                    NotesCompanion.insert(
                      id: row['id']!,
                      title: Value(row['title'] ?? ''),
                      body: Value(row['body'] ?? ''),
                      folderId: Value(_nullIfEmpty(row['folder'])),
                      pinned: Value(_bool(row['pinned'])),
                      favorite: Value(_bool(row['favorite'])),
                      archived: Value(_bool(row['archived'])),
                      createdAt: _date(row['created_at']) ?? DateTime.now(),
                      updatedAt: _date(row['updated_at']) ?? DateTime.now(),
                    ),
                  );
            }
          case tasks:
            for (final row in entry.value) {
              await _db
                  .into(_db.taskEntries)
                  .insertOnConflictUpdate(
                    TaskEntriesCompanion.insert(
                      id: row['id']!,
                      title: row['title']!,
                      notes: Value(_nullIfEmpty(row['notes'])),
                      priority:
                          _enum(TaskPriority.values, row['priority']) ??
                          TaskPriority.normal,
                      status:
                          _enum(TaskStatus.values, row['status']) ??
                          TaskStatus.open,
                      dueAt: Value(_date(row['due_at'])),
                      completedAt: Value(_date(row['completed_at'])),
                      createdAt: _date(row['created_at']) ?? DateTime.now(),
                      updatedAt: DateTime.now(),
                    ),
                  );
            }
          case habits:
            for (final row in entry.value) {
              await _db
                  .into(_db.habits)
                  .insertOnConflictUpdate(
                    HabitsCompanion.insert(
                      id: row['id']!,
                      name: row['name']!,
                      schedule: _schedule(row['schedule']) ?? '1111111',
                      reminderMinutes: Value(
                        int.tryParse(row['reminder_minutes'] ?? ''),
                      ),
                      archived: Value(_bool(row['archived'])),
                      createdAt: _date(row['created_at']) ?? DateTime.now(),
                    ),
                  );
            }
          case tasbeeh:
            for (final row in entry.value) {
              await _db
                  .into(_db.tasbeehSessions)
                  .insertOnConflictUpdate(
                    TasbeehSessionsCompanion.insert(
                      id: row['id']!,
                      target: int.parse(row['target']!),
                      count: int.parse(row['count']!),
                      finishedAt: _date(row['finished_at']) ?? DateTime.now(),
                    ),
                  );
            }
          case transactions:
            for (final row in entry.value) {
              final account = await _accountOrCreate(
                row['account'] ?? '',
                row['currency'] ?? '',
              );
              if (account == null) continue;
              await _db
                  .into(_db.txnEntries)
                  .insertOnConflictUpdate(
                    TxnEntriesCompanion.insert(
                      id: row['id']!,
                      type:
                          _enum(TxnType.values, row['type']) ?? TxnType.expense,
                      amountMinor: _minor(row['amount'] ?? '0'),
                      currency: row['currency']?.isNotEmpty == true
                          ? row['currency']!
                          : account.currency,
                      occurredAt: _date(row['occurred_at']) ?? DateTime.now(),
                      accountId: account.id,
                      categoryId: Value(
                        await _categoryNamed(row['category'] ?? ''),
                      ),
                      payee: Value(_nullIfEmpty(row['payee'])),
                      note: Value(_nullIfEmpty(row['note'])),
                      createdAt: DateTime.now(),
                      updatedAt: DateTime.now(),
                    ),
                  );
            }
        }
      }
    });
  }

  SheetTable _table(String kind, List<Map<String, String>> rows) {
    final columns = _columns[kind]!;
    return SheetTable(
      name: sheetTitles[kind]!,
      rows: [
        [for (final column in columns) column.header],
        for (final row in rows)
          [for (final column in columns) row[column.key] ?? ''],
      ],
    );
  }

  /// Which kind of record a sheet holds: by its name, or failing that by the
  /// header it carries.
  String? _kindOf(SheetTable table) {
    final name = table.name.trim();
    for (final kind in sheetOrder) {
      if (name == sheetTitles[kind] || name.toLowerCase() == kind) return kind;
    }
    final header = table.rows.isEmpty
        ? const <String>[]
        : table.rows.first.map((cell) => cell.trim()).toList();
    for (final kind in sheetOrder) {
      final wanted = _columns[kind]!
          .where((column) => column.required)
          .every((column) => header.contains(column.header));
      if (wanted) return kind;
    }
    // A file with one sheet and a title column is a list of notes.
    if (header.contains('العنوان') && header.contains('النص')) return notes;
    return null;
  }

  List<Map<String, String>> _readRows(
    String kind,
    SheetTable table,
    List<SheetImportError> errors,
  ) {
    final columns = _columns[kind]!;
    if (table.rows.isEmpty) return const [];
    final header = table.rows.first.map((cell) => cell.trim()).toList();
    final index = <String, int>{};
    for (final column in columns) {
      final at = header.indexOf(column.header);
      if (at >= 0) index[column.key] = at;
    }
    final missing = [
      for (final column in columns)
        if (column.required && !index.containsKey(column.key)) column.header,
    ];
    if (missing.isNotEmpty) {
      errors.add(
        SheetImportError(
          sheet: table.name,
          row: 1,
          message: 'أعمدة ناقصة: ${missing.join('، ')}',
        ),
      );
      return const [];
    }

    final rows = <Map<String, String>>[];
    for (var r = 1; r < table.rows.length; r++) {
      final raw = table.rows[r];
      final values = <String, String>{
        for (final column in columns)
          if (index[column.key] case final at? when at < raw.length)
            column.key: raw[at].trim()
          else
            column.key: '',
      };
      final empty = values.values.every((value) => value.isEmpty);
      if (empty) continue;
      final problem = _validate(kind, values);
      if (problem != null) {
        errors.add(
          SheetImportError(sheet: table.name, row: r + 1, message: problem),
        );
        continue;
      }
      values['id'] = values['id']!.isNotEmpty
          ? values['id']!
          : 'sheet-${DateTime.now().microsecondsSinceEpoch}-$r';
      rows.add(values);
    }
    return rows;
  }

  String? _validate(String kind, Map<String, String> values) {
    for (final column in _columns[kind]!) {
      if (column.required && (values[column.key] ?? '').isEmpty) {
        return '${column.header} فاضي';
      }
    }
    switch (kind) {
      case tasbeeh:
        if (int.tryParse(values['target'] ?? '') == null) {
          return 'الهدف مش رقم';
        }
        if (int.tryParse(values['count'] ?? '') == null) {
          return 'العدد مش رقم';
        }
        if (_date(values['finished_at']) == null) return 'الوقت مش مفهوم';
      case tasks:
        if (_date(values['due_at'] ?? '') == null &&
            (values['due_at'] ?? '').isNotEmpty) {
          return 'الاستحقاق مش تاريخ';
        }
      case transactions:
        if (_enum(TxnType.values, values['type']) == null) {
          return 'النوع لازم يكون income أو expense أو transfer';
        }
        if (double.tryParse(values['amount'] ?? '') == null) {
          return 'المبلغ مش رقم';
        }
        if (_date(values['occurred_at']) == null) return 'التاريخ مش مفهوم';
      case habits:
        final schedule = values['schedule'] ?? '';
        if (schedule.isNotEmpty && _schedule(schedule) == null) {
          return 'الأيام لازم تكون 7 خانات من 0 و1';
        }
    }
    return null;
  }

  /// The account a money row names, made when the file names one this install
  /// does not have yet: a spreadsheet brought into a fresh app carries its own
  /// accounts, and refusing the row would lose the money it records.
  Future<AccountRow?> _accountOrCreate(String name, String currency) async {
    final known = await _accountNamed(name);
    if (known != null || name.trim().isEmpty) return known;
    final now = DateTime.now();
    final id = 'sheet-account-${now.microsecondsSinceEpoch}';
    await _db
        .into(_db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: id,
            name: name.trim(),
            type: AccountType.cash,
            currency: currency.trim().length == 3 ? currency.trim() : 'EGP',
            createdAt: now,
            updatedAt: now,
          ),
        );
    return _accountNamed(name);
  }

  Future<AccountRow?> _accountNamed(String name) async {
    if (name.isEmpty) return null;
    final rows = await _db.select(_db.accounts).get();
    for (final row in rows) {
      if (row.name.trim() == name.trim()) return row;
    }
    return null;
  }

  Future<String?> _categoryNamed(String name) async {
    if (name.isEmpty) return null;
    final rows = await _db.select(_db.categories).get();
    for (final row in rows) {
      if (row.name.trim() == name.trim()) return row.id;
    }
    return null;
  }

  static String _flag(bool value) => value ? 'نعم' : 'لا';

  static bool _bool(String? value) {
    final text = (value ?? '').trim().toLowerCase();
    return text == 'نعم' || text == 'true' || text == '1' || text == 'yes';
  }

  static String? _nullIfEmpty(String? value) =>
      (value ?? '').trim().isEmpty ? null : value!.trim();

  static String _money(int minor) => (minor / 100).toStringAsFixed(2);

  static int _minor(String amount) =>
      ((double.tryParse(amount.replaceAll(',', '.')) ?? 0) * 100).round();

  static String _stamp(DateTime value) {
    final local = value.toLocal();
    String two(int number) => number.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  static DateTime? _date(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    return DateTime.tryParse(text.replaceFirst(' ', 'T'));
  }

  static String? _schedule(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    if (text.length != 7) return null;
    if (!RegExp(r'^[01]{7}$').hasMatch(text)) return null;
    return text;
  }

  static T? _enum<T extends Enum>(List<T> values, String? name) {
    final text = (name ?? '').trim().toLowerCase();
    for (final value in values) {
      if (value.name == text) return value;
    }
    return null;
  }
}

class _Column {
  const _Column(this.key, this.header, {this.required = false});

  final String key;
  final String header;
  final bool required;
}
