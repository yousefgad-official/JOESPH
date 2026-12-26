import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/assistant/assistant_key_store.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_assistant_repository.dart';
import 'package:joesph/domain/models/assistant.dart';

/// The key the user pastes is a secret: it lives in the device keystore, never
/// in the database, and the database is what leaves the device in a backup.
void main() {
  late AppDatabase db;
  late InMemoryAssistantKeyStore keyStore;
  late DriftAssistantRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    keyStore = InMemoryAssistantKeyStore();
    repository = DriftAssistantRepository(db, keyStore: keyStore);
  });

  tearDown(() => db.close());

  test('the Gemini preset is a complete provider on its own', () {
    expect(AssistantConfig.geminiBaseUrl, startsWith('https://'));
    expect(
      Uri.parse(AssistantConfig.geminiBaseUrl).host,
      'generativelanguage.googleapis.com',
    );
    expect(AssistantConfig.geminiModel, isNotEmpty);
    expect(AssistantConfig.geminiKeyPage, 'aistudio.google.com/apikey');
  });

  test('saving a key leaves the database column empty', () async {
    await repository.saveConfig(
      const AssistantConfig(
        baseUrl: AssistantConfig.geminiBaseUrl,
        model: AssistantConfig.geminiModel,
        apiKey: 'AIza-test-key-not-a-real-one',
      ),
    );

    final row = await db.select(db.assistantConfigs).getSingle();
    expect(
      row.apiKey,
      isEmpty,
      reason: 'the database is exported as a backup; a key must not travel',
    );
    expect(row.baseUrl, AssistantConfig.geminiBaseUrl);
    expect(row.model, AssistantConfig.geminiModel);
    expect(await keyStore.read(), 'AIza-test-key-not-a-real-one');
  });

  test('the key is read back from the keystore, not from the row', () async {
    await repository.saveConfig(
      const AssistantConfig(
        baseUrl: AssistantConfig.geminiBaseUrl,
        model: AssistantConfig.geminiModel,
        apiKey: 'AIza-test-key',
      ),
    );

    final config = await repository.watchConfig().first;
    expect(config.apiKey, 'AIza-test-key');
    expect(config.isSecure, isTrue);
  });

  test('a key written by an older version is moved out of the database',
      () async {
    await repository.saveConfig(
      const AssistantConfig(
        baseUrl: AssistantConfig.geminiBaseUrl,
        model: AssistantConfig.geminiModel,
      ),
    );
    // An old install: the key sat in the column.
    await db.update(db.assistantConfigs).write(
      const AssistantConfigsCompanion(apiKey: Value('old-plain-key')),
    );
    await keyStore.clear();

    final config = await repository.watchConfig().first;
    expect(config.apiKey, 'old-plain-key');
    expect(await keyStore.read(), 'old-plain-key');
    final row = await db.select(db.assistantConfigs).getSingle();
    expect(row.apiKey, isEmpty, reason: 'the plain copy is wiped for good');
  });
}
