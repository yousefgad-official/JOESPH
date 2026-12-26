import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/assistant/assistant_key_store.dart';
import '../../domain/models/assistant.dart';
import '../../domain/repositories/assistant_repository.dart';
import '../db/app_database.dart';

class DriftAssistantRepository implements AssistantRepository {
  DriftAssistantRepository(this._db, {this.keyStore = const SecureAssistantKeyStore()});

  final AppDatabase _db;

  /// The API key is a secret, so it is kept in the platform keystore and never
  /// in the database, which is exported as a backup.
  final AssistantKeyStore keyStore;

  @override
  Stream<List<AssistantMessage>> watchMessages() {
    final query = _db.select(_db.assistantMessages)
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)])
      ..limit(500);
    return query.watch().map(
      (rows) => rows
          .map(
            (row) => AssistantMessage(
              id: row.id,
              role: row.role,
              content: row.content,
              createdAt: row.createdAt,
            ),
          )
          .toList(),
    );
  }

  @override
  Future<String> addMessage(String role, String content) async {
    final id = const Uuid().v4();
    await _db
        .into(_db.assistantMessages)
        .insert(
          AssistantMessagesCompanion.insert(
            id: id,
            role: role,
            content: content,
            createdAt: DateTime.now(),
          ),
        );
    return id;
  }

  @override
  Future<void> updateMessage(String id, String content) async {
    await (_db.update(_db.assistantMessages)..where((t) => t.id.equals(id)))
        .write(AssistantMessagesCompanion(content: Value(content)));
  }

  @override
  Future<void> clearMessages() async {
    await _db.delete(_db.assistantMessages).go();
  }

  Future<AssistantConfigRow> _ensureConfig() async {
    final existing = await _db.select(_db.assistantConfigs).getSingleOrNull();
    if (existing != null) return existing;
    await _db
        .into(_db.assistantConfigs)
        .insert(
          AssistantConfigsCompanion.insert(updatedAt: DateTime.now()),
        );
    return _db.select(_db.assistantConfigs).getSingle();
  }

  @override
  Stream<AssistantConfig> watchConfig() async* {
    final row = await _ensureConfig();
    // A key written by an older version sat in the database in plain text.
    // Move it to the keystore once, then blank the column for good.
    if (row.apiKey.trim().isNotEmpty) {
      await keyStore.write(row.apiKey);
      await (_db.update(_db.assistantConfigs)..where((t) => t.id.equals(row.id)))
          .write(const AssistantConfigsCompanion(apiKey: Value('')));
    }
    yield* _db.select(_db.assistantConfigs).watchSingle().asyncMap((
      row,
    ) async {
      final key = await keyStore.read();
      return AssistantConfig(
        baseUrl: row.baseUrl,
        model: row.model,
        apiKey: key,
      );
    });
  }

  @override
  Future<void> saveConfig(AssistantConfig config) async {
    final row = await _ensureConfig();
    await keyStore.write(config.apiKey);
    await (_db.update(_db.assistantConfigs)..where((t) => t.id.equals(row.id)))
        .write(
          AssistantConfigsCompanion(
            baseUrl: Value(config.baseUrl.trim()),
            model: Value(config.model.trim()),
            // Never in the database, and therefore never in a backup.
            apiKey: const Value(''),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }
}
