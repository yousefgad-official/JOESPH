import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/assistant/assistant_key_store.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_assistant_repository.dart';
import 'package:joesph/domain/models/assistant.dart';

void main() {
  late AppDatabase db;
  late DriftAssistantRepository repository;
  late InMemoryAssistantKeyStore keys;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    keys = InMemoryAssistantKeyStore();
    repository = DriftAssistantRepository(db, keyStore: keys);
  });

  tearDown(() => db.close());

  test('messages are kept in order and can be cleared', () async {
    await repository.addMessage('user', 'السلام عليكم');
    await repository.addMessage('assistant', 'وعليكم السلام');

    final messages = await repository.watchMessages().first;
    expect(messages, hasLength(2));
    expect(messages.first.isUser, isTrue);
    expect(messages.last.isUser, isFalse);

    await repository.clearMessages();
    expect(await repository.watchMessages().first, isEmpty);
  });

  test('the provider is unconfigured until a base URL and a model are saved',
      () async {
    final empty = await repository.watchConfig().first;
    expect(empty.isConfigured, isFalse);

    // A provider address and a model are not enough: nothing can be asked
    // without a key, so the assistant stays off until one is saved.
    await repository.saveConfig(
      const AssistantConfig(baseUrl: 'https://api.example.com/v1', model: 'm1'),
    );
    final withoutKey = await repository.watchConfig().first;
    expect(withoutKey.isConfigured, isFalse);

    await repository.saveConfig(
      const AssistantConfig(
        baseUrl: 'https://api.example.com/v1',
        model: 'm1',
        apiKey: 'k',
      ),
    );

    final saved = await repository.watchConfig().first;
    expect(saved.isConfigured, isTrue);
    expect(
      saved.completionsUri.toString(),
      'https://api.example.com/v1/chat/completions',
    );
  });

  test('a trailing slash in the base URL does not double up', () async {
    await repository.saveConfig(
      const AssistantConfig(
        baseUrl: 'https://api.example.com/v1/',
        model: 'm1',
        apiKey: 'sk-test',
      ),
    );
    final saved = await repository.watchConfig().first;
    expect(
      saved.completionsUri.toString(),
      'https://api.example.com/v1/chat/completions',
    );
  });

  test('the API key is kept out of the database', () async {
    await repository.saveConfig(
      const AssistantConfig(
        baseUrl: 'https://api.example.com/v1',
        model: 'model',
        apiKey: 'sk-secret',
      ),
    );

    // The keystore has it, the row does not.
    expect(await keys.read(), 'sk-secret');
    final row = await db.select(db.assistantConfigs).getSingle();
    expect(row.apiKey, isEmpty);
    expect((await repository.watchConfig().first).apiKey, 'sk-secret');
  });

  test('a key an older version stored in the database is moved out', () async {
    await db
        .into(db.assistantConfigs)
        .insert(
          AssistantConfigsCompanion.insert(
            baseUrl: const Value('https://api.example.com/v1'),
            model: const Value('model'),
            apiKey: const Value('sk-legacy'),
            updatedAt: DateTime(2026, 12, 1),
          ),
        );

    final config = await repository.watchConfig().first;

    expect(config.apiKey, 'sk-legacy');
    expect(await keys.read(), 'sk-legacy');
    final row = await db.select(db.assistantConfigs).getSingle();
    expect(row.apiKey, isEmpty);
  });
}
