import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/assistant.dart';

/// What went wrong, in the four shapes the user can act on.
enum AssistantFailure {
  /// No key at all: the assistant cannot ask anyone anything.
  noKey,

  /// The provider refused the key.
  badKey,

  /// Too many requests, or the quota for the day is gone.
  rateLimited,

  /// The request never reached the provider, or the answer stopped midway.
  disconnected,

  /// Anything else the provider answered with an error.
  provider,
}

/// One line the assistant screen can show while an answer is being written.
class AssistantChunk {
  const AssistantChunk.text(this.text) : failure = null;
  const AssistantChunk.failed(this.failure) : text = '';

  final String text;
  final AssistantFailure? failure;
}

/// Streams a reply from the provider's SSE endpoint.
///
/// The request is the same one the non-streaming path builds, with `stream`
/// turned on; each `data:` line carries a delta, and `[DONE]` ends it. A
/// provider that refuses the request answers with a status code and no stream,
/// so the status is read before anything is parsed.
Stream<AssistantChunk> streamAssistantReply({
  required http.Client client,
  required AssistantConfig config,
  required List<AssistantMessage> history,
  required String question,
  String? system,
}) async* {
  if (!config.hasKey) {
    yield const AssistantChunk.failed(AssistantFailure.noKey);
    return;
  }

  final request = http.Request('POST', config.streamUri)
    ..headers.addAll({
      'Content-Type': 'application/json',
      'Accept': 'text/event-stream',
      'Authorization': 'Bearer ${config.effectiveKey}',
    })
    ..body = jsonEncode(
      assistantRequestBody(
        config,
        history,
        question: question,
        system: system,
        stream: true,
      ),
    );

  final http.StreamedResponse response;
  try {
    response = await client.send(request);
  } catch (_) {
    yield const AssistantChunk.failed(AssistantFailure.disconnected);
    return;
  }

  if (response.statusCode == 401 || response.statusCode == 403) {
    yield const AssistantChunk.failed(AssistantFailure.badKey);
    return;
  }
  if (response.statusCode == 429) {
    yield const AssistantChunk.failed(AssistantFailure.rateLimited);
    return;
  }
  if (response.statusCode < 200 || response.statusCode >= 300) {
    yield const AssistantChunk.failed(AssistantFailure.provider);
    return;
  }

  var sawAnything = false;
  try {
    await for (final line
        in response.stream
            .transform(utf8.decoder)
            .transform(const LineSplitter())) {
      if (!line.startsWith('data:')) continue;
      final payload = line.substring(5).trim();
      if (payload.isEmpty) continue;
      if (payload == '[DONE]') break;
      final decoded = _deltaOf(payload);
      if (decoded == null) continue;
      sawAnything = true;
      yield AssistantChunk.text(decoded);
    }
  } catch (_) {
    // The stream broke after the headers: what arrived is real, but the
    // answer is not finished.
    yield const AssistantChunk.failed(AssistantFailure.disconnected);
    return;
  }

  if (!sawAnything) {
    yield const AssistantChunk.failed(AssistantFailure.provider);
  }
}

/// The text in one SSE payload, or null when the line carries none.
String? _deltaOf(String payload) {
  try {
    final body = jsonDecode(payload);
    if (body is! Map) return null;
    final choices = body['choices'];
    if (choices is! List || choices.isEmpty) return null;
    final first = choices.first;
    if (first is! Map) return null;
    final delta = first['delta'];
    final text = delta is Map ? delta['content'] : null;
    return text is String && text.isNotEmpty ? text : null;
  } catch (_) {
    return null;
  }
}
