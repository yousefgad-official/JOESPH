import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/domain/models/assistant.dart';

/// The model only sees what the request carries. The history is stored
/// oldest-first, so the window has to come off the end: a request built from
/// the first ten messages would answer the user's first question forever.
void main() {
  AssistantMessage message(int i) => AssistantMessage(
    id: 'm$i',
    role: i.isEven ? 'user' : 'assistant',
    content: 'رسالة $i',
    createdAt: DateTime(2026, 12, 19, 10, i),
  );

  test('a short conversation is sent whole, oldest first', () {
    final history = [message(0), message(1), message(2)];
    final window = contextWindow(history);
    expect(window.length, 3);
    expect(window.first.content, 'رسالة 0');
    expect(window.last.content, 'رسالة 2');
  });

  test('a long conversation sends the question and the ten before it', () {
    final history = [for (var i = 0; i < 25; i++) message(i)];
    final window = contextWindow(history);
    expect(window.length, 11, reason: 'ten of context plus the question');
    expect(window.first.content, 'رسالة 14');
    expect(window.last.content, 'رسالة 24', reason: 'the newest message is in');
  });

  bodyTests();

  test('the message the user just typed is always inside the window', () {
    final history = [for (var i = 0; i < 40; i++) message(i)];
    final justTyped = AssistantMessage(
      id: 'new',
      role: 'user',
      content: 'ما هي مهامي اليوم؟',
      createdAt: DateTime(2026, 12, 19, 11),
    );
    final window = contextWindow([...history, justTyped]);
    expect(window.last.content, 'ما هي مهامي اليوم؟');
  });
}

/// The body itself, not the helper: this is what the provider receives.
void bodyTests() {
  test('the body carries the question and the ten before it', () {
    const config = AssistantConfig(
      baseUrl: 'https://api.example.com/v1',
      model: 'model-name',
    );
    final history = [
      for (var i = 0; i < 24; i++)
        AssistantMessage(
          id: 'm$i',
          role: i.isEven ? 'user' : 'assistant',
          content: 'رسالة $i',
          createdAt: DateTime(2026, 12, 19, 10, i),
        ),
    ];

    // The history passed in is what was stored before the question was typed.
    final body = assistantRequestBody(
      config,
      history,
      question: 'ما هي مهامي اليوم؟',
    );
    final messages = (body['messages'] as List).cast<Map<String, String>>();

    expect(body['model'], 'model-name');
    expect(messages.length, 11);
    expect(messages.last['content'], 'ما هي مهامي اليوم؟');
    expect(messages.last['role'], 'user');
    expect(messages.first['content'], 'رسالة 14');
  });

  test('a first message is sent alone, not as an empty request', () {
    const config = AssistantConfig(
      baseUrl: 'https://api.example.com/v1',
      model: 'model-name',
    );
    final body = assistantRequestBody(
      config,
      const <AssistantMessage>[],
      question: 'أول سؤال',
    );
    final messages = (body['messages'] as List).cast<Map<String, String>>();
    expect(messages.length, 1);
    expect(messages.single['content'], 'أول سؤال');
  });
}
