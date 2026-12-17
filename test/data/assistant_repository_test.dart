import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_assistant_repository.dart';
import 'package:joesph/domain/models/assistant.dart';

void main() {
  late AppDatabase db;
  late DriftAssistantRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftAssistantRepository(db);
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

    await repository.saveConfig(
      const AssistantConfig(baseUrl: 'https://api.example.com/v1', model: 'm1'),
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
}
