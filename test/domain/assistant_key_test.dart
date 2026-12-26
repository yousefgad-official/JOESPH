import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/domain/models/assistant.dart';

/// Where the assistant's key comes from, and which model it asks.
void main() {
  test('a build with a key needs nothing from the user', () {
    // The define is empty in a test build, so this checks the fallback path.
    const config = AssistantConfig();
    expect(AssistantConfig.builtInKey, '');
    expect(config.hasKey, isFalse);
    expect(config.isConfigured, isFalse);
  });

  test('the user key wins over the built-in one', () {
    const config = AssistantConfig(apiKey: 'user-key');
    expect(config.effectiveKey, 'user-key');
    expect(config.hasKey, isTrue);
    expect(config.isConfigured, isTrue);
  });

  test('an empty endpoint falls back to the Gemini one', () {
    const config = AssistantConfig(apiKey: 'k');
    expect(
      config.completionsUri.toString(),
      'https://generativelanguage.googleapis.com/v1beta/openai/chat/completions',
    );
  });

  test('a short question uses the small model', () {
    const config = AssistantConfig(apiKey: 'k');
    expect(config.modelFor('النهاردة عندي إيه؟'), AssistantConfig.geminiModel);
  });

  test('a long message switches to the larger model', () {
    const config = AssistantConfig(apiKey: 'k');
    final long = 'سؤال ' * 400;
    expect(config.modelFor(long), AssistantConfig.geminiLongModel);
  });

  test('a model the user chose is kept whatever the length', () {
    const config = AssistantConfig(apiKey: 'k', model: 'gemini-2.5-pro');
    expect(config.modelFor('سؤال ' * 400), 'gemini-2.5-pro');
  });

  test('the body carries the model the config chose for the question', () {
    const config = AssistantConfig(apiKey: 'k');
    final body = assistantRequestBody(config, const [], question: 'مرحبا');
    expect(body['model'], AssistantConfig.geminiModel);
  });
}
