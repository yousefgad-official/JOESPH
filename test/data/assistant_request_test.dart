import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/assistant/assistant_key_store.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_assistant_repository.dart';
import 'package:joesph/domain/models/assistant.dart';

/// The unit test on the window proves the helper. This one proves the order the
/// page follows: read the stored history, then store the question, then build
/// the body. Reading after the insert is what left the question out of the
/// request, because the stream had not emitted yet.
void main() {
  test('the body built the way the page builds it carries the question',
      () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = DriftAssistantRepository(
      db,
      keyStore: InMemoryAssistantKeyStore(),
    );
    const config = AssistantConfig(
      baseUrl: 'https://api.example.com/v1',
      model: 'model-name',
    );
    await repository.saveConfig(config);
    for (var i = 0; i < 24; i++) {
      await repository.addMessage(i.isEven ? 'user' : 'assistant', 'رسالة $i');
    }

    // Exactly what the page does, in the same order.
    final priorHistory = await repository.watchMessages().first;
    const question = 'ما هي مهامي اليوم؟';
    await repository.addMessage('user', question);
    final body = assistantRequestBody(config, priorHistory, question: question);

    final messages = (body['messages'] as List).cast<Map<String, dynamic>>();
    expect(messages.length, 11);
    expect(messages.last['content'], question);
    expect(messages.last['role'], 'user');
    expect(messages.first['content'], 'رسالة 14');

    // And the stored history now ends with the same question, so the next
    // request reads it as context rather than losing it.
    final stored = await repository.watchMessages().first;
    expect(stored.last.content, question);
  });
}
