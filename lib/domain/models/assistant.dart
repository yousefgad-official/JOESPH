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

  /// The chat completions endpoint for an OpenAI-compatible provider.
  Uri get completionsUri {
    final base = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$base/chat/completions');
  }
}
