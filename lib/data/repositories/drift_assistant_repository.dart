import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/assistant.dart';
import '../../domain/repositories/assistant_repository.dart';
import '../db/app_database.dart';

class DriftAssistantRepository implements AssistantRepository {
  DriftAssistantRepository(this._db);

  final AppDatabase _db;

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
  Future<void> addMessage(String role, String content) async {
    await _db
        .into(_db.assistantMessages)
        .insert(
          AssistantMessagesCompanion.insert(
            id: const Uuid().v4(),
            role: role,
            content: content,
            createdAt: DateTime.now(),
          ),
        );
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
    await _ensureConfig();
    yield* _db.select(_db.assistantConfigs).watchSingle().map(
      (row) => AssistantConfig(
        baseUrl: row.baseUrl,
        model: row.model,
        apiKey: row.apiKey,
      ),
    );
  }

  @override
  Future<void> saveConfig(AssistantConfig config) async {
    final row = await _ensureConfig();
    await (_db.update(_db.assistantConfigs)..where((t) => t.id.equals(row.id)))
        .write(
          AssistantConfigsCompanion(
            baseUrl: Value(config.baseUrl.trim()),
            model: Value(config.model.trim()),
            apiKey: Value(config.apiKey.trim()),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }
}
