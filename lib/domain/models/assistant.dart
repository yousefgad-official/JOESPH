/// One message in the assistant conversation.
class AssistantMessage {
  const AssistantMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
  });

  final String id;

  /// "user" or "assistant".
  final String role;
  final String content;
  final DateTime createdAt;

  bool get isUser => role == 'user';
}

/// The provider the user brings themselves. JOESPH ships no key and pays for no
/// API: the screen is useless until the user fills this in, and it says so.
class AssistantConfig {
  const AssistantConfig({
    this.baseUrl = '',
    this.model = '',
    this.apiKey = '',
  });

  final String baseUrl;
  final String model;
  final String apiKey;

  bool get isConfigured =>
      baseUrl.trim().isNotEmpty && model.trim().isNotEmpty;

  /// Google's OpenAI-compatible endpoint and the model the app offers for it.
  /// The user pastes a key of their own; the app ships no key, and none is
  /// written anywhere in the repository or the build.
  static const String geminiBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta/openai/';
  static const String geminiModel = 'gemini-2.5-flash';

  /// Where a key of the user's own comes from.
  static const String geminiKeyPage = 'aistudio.google.com/apikey';

  /// The key travels in a header on every request, so the endpoint has to be
  /// encrypted. Plain http would put the user's key on the wire in clear.
  bool get isSecure => Uri.tryParse(baseUrl.trim())?.scheme == 'https';

  /// The chat completions endpoint for an OpenAI-compatible provider.
  Uri get completionsUri {
    final base = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$base/chat/completions');
  }
}

/// What the model is sent as context, oldest first.
///
/// The stored history is oldest-first, so taking the first ten would send the
/// oldest ten and leave the question the user just typed out of the request.
///
/// The window is the question just typed plus the ten messages before it: the
/// screen tells the user their question travels with the last ten messages,
/// and that sentence has to be true. Eleven in total, then.
List<AssistantMessage> contextWindow(
  List<AssistantMessage> history, {
  int max = 11,
}) => history.length <= max ? history : history.sublist(history.length - max);

/// The JSON body the assistant puts on the wire. It lives here, on its own, so
/// a test can read exactly what is sent instead of trusting the widget.
///
/// [history] is what was stored before the question was typed; the question is
/// appended here. Reading the stored history after the insert was the bug: the
/// stream had not emitted yet, so the model got old messages and no question.
Map<String, Object?> assistantRequestBody(
  AssistantConfig config,
  List<AssistantMessage> history, {
  required String question,
  String? system,
  int max = 11,
}) {
  final context = history.length <= max - 1
      ? history
      : history.sublist(history.length - (max - 1));
  return {
    'model': config.model,
    'messages': [
      // What the permissions tab allows the model to know. Absent when nothing
      // is switched on, so a request with every permission off carries the
      // conversation and nothing else.
      if (system != null && system.trim().isNotEmpty)
        {'role': 'system', 'content': system.trim()},
      for (final message in context)
        {'role': message.role, 'content': message.content},
      {'role': 'user', 'content': question},
    ],
  };
}
