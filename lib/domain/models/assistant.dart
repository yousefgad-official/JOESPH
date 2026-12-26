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

  /// A build that carries a key needs nothing from the user: the endpoint and
  /// the model fall back to Google's own.
  bool get isConfigured => hasKey;

  /// Google's OpenAI-compatible endpoint and the model the app offers for it.
  ///
  /// The key the app is built with comes from the build machine, never from
  /// this file: `flutter build --dart-define=GEMINI_KEY=...`, which the build
  /// script fills from `local.properties` (`gemini.key`) or from the
  /// `JOE_GEMINI_API_KEY` environment variable. Nothing secret is written in
  /// the repository, and a build without the define simply has no built-in key
  /// and asks the user for their own.
  static const String geminiBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta/openai/';

  /// The model the app asks for by default, and the one it switches to when a
  /// message is long enough to want the bigger model.
  static const String geminiModel = 'gemini-flash-lite-latest';
  static const String geminiLongModel = 'gemini-3-flash-preview';

  /// Roughly where a message stops being a short question: past this the reply
  /// is asked of the larger model.
  static const int longMessageChars = 1200;

  /// The key baked in at build time, empty when the build had none.
  static const String builtInKey = String.fromEnvironment('GEMINI_KEY');

  /// The key a request uses: the user's own if they pasted one, otherwise the
  /// one the build carried.
  String get effectiveKey {
    final own = apiKey.trim();
    return own.isNotEmpty ? own : builtInKey.trim();
  }

  bool get hasKey => effectiveKey.isNotEmpty;

  /// The model to ask for this message: the configured one when the user chose
  /// it, otherwise the small model, raised to the larger one for a long
  /// message.
  String modelFor(String question) {
    final chosen = model.trim();
    if (chosen.isNotEmpty) return chosen;
    return question.length >= longMessageChars
        ? geminiLongModel
        : geminiModel;
  }

  /// Where a key of the user's own comes from.
  static const String geminiKeyPage = 'aistudio.google.com/apikey';

  /// The key travels in a header on every request, so the endpoint has to be
  /// encrypted. Plain http would put the user's key on the wire in clear.
  bool get isSecure => Uri.tryParse(baseUrl.trim())?.scheme == 'https';

  /// The chat completions endpoint for an OpenAI-compatible provider.
  /// The same endpoint, asked to stream.
  Uri get streamUri => completionsUri;

  Uri get completionsUri {
    final base = (baseUrl.trim().isEmpty ? geminiBaseUrl : baseUrl.trim())
        .replaceAll(RegExp(r'/+$'), '');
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
  bool stream = false,
}) {
  final context = history.length <= max - 1
      ? history
      : history.sublist(history.length - (max - 1));
  return {
    'model': config.modelFor(question),
    if (stream) 'stream': true,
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
