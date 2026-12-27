import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/domain/models/assistant.dart';

/// Where the assistant's key comes from, and which model it asks.
void main() {
  test('there is no key in the build at all', () {
    // The owner's decision: the key is the user's own, pasted in settings. A
    // build with no key is off until then.
    const config = AssistantConfig();
    expect(config.hasKey, isFalse);
    expect(config.isConfigured, isFalse);
  });

  test('the key is the one the user saved', () {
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

  test('the default model is one Google serves today', () {
    // The previous default was retired and answered 404, which the screen could
    // only report as "the provider could not be reached".
    expect(AssistantConfig.geminiModel, isNotEmpty);
    expect(AssistantConfig.geminiModels, contains(AssistantConfig.geminiModel));
    expect(
      AssistantConfig.geminiModels,
      contains(AssistantConfig.geminiLongModel),
    );
    expect(AssistantConfig.geminiModel, isNot('gemini-flash-lite-latest'));
  });

  test('an empty endpoint is Google, a typed one is the user\'s own', () {
    expect(const AssistantConfig().isGemini, isTrue);
    expect(
      const AssistantConfig(baseUrl: AssistantConfig.geminiBaseUrl).isGemini,
      isTrue,
    );
    expect(
      const AssistantConfig(baseUrl: 'https://api.example.com/v1').isGemini,
      isFalse,
    );
  });
}
