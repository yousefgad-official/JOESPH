import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:joesph/core/assistant/assistant_stream.dart';
import 'package:joesph/domain/models/assistant.dart';

/// The streaming path: what it sends, what it reads back, and what it says when
/// the provider refuses.
http.Client _client(Future<http.StreamedResponse> Function(http.BaseRequest) handler) =>
    _FakeClient(handler);

class _FakeClient extends http.BaseClient {
  _FakeClient(this._handler);
  final Future<http.StreamedResponse> Function(http.BaseRequest) _handler;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _handler(request);
}

http.StreamedResponse _sse(List<String> payloads, {int status = 200}) {
  final lines = [
    for (final payload in payloads) 'data: $payload\n',
    'data: [DONE]\n',
  ];
  return http.StreamedResponse(
    Stream.fromIterable(lines.map(utf8.encode)),
    status,
  );
}

String _delta(String text) => jsonEncode({
  'choices': [
    {
      'delta': {'content': text},
    },
  ],
});

void main() {
  const config = AssistantConfig(apiKey: 'k');

  Future<List<AssistantChunk>> collect(Stream<AssistantChunk> stream) =>
      stream.toList();

  test('a streamed answer arrives in the order it was written', () async {
    final chunks = await collect(
      streamAssistantReply(
        client: _client((_) async => _sse([_delta('أهلاً '), _delta('يا يوسف')])),
        config: config,
        history: const [],
        question: 'مرحبا',
      ),
    );
    expect(chunks.map((c) => c.text).join(), 'أهلاً يا يوسف');
    expect(chunks.every((c) => c.failure == null), isTrue);
  });

  test('the request asks for a stream and carries the key', () async {
    late http.BaseRequest seen;
    await collect(
      streamAssistantReply(
        client: _client((request) async {
          seen = request;
          return _sse([_delta('تم')]);
        }),
        config: config,
        history: const [],
        question: 'سؤال',
      ),
    );
    final body = jsonDecode((seen as http.Request).body) as Map<String, Object?>;
    expect(body['stream'], isTrue);
    expect(body['model'], AssistantConfig.geminiModel);
    expect(seen.headers['Authorization'], 'Bearer k');
  });

  test('no key means the assistant says so instead of calling anyone', () async {
    var called = false;
    final chunks = await collect(
      streamAssistantReply(
        client: _client((_) async {
          called = true;
          return _sse([_delta('x')]);
        }),
        config: const AssistantConfig(),
        history: const [],
        question: 'سؤال',
      ),
    );
    expect(called, isFalse);
    expect(chunks.single.failure, AssistantFailure.noKey);
  });

  test('a refused key is reported as a key problem', () async {
    final chunks = await collect(
      streamAssistantReply(
        client: _client((_) async => _sse(const [], status: 401)),
        config: config,
        history: const [],
        question: 'سؤال',
      ),
    );
    expect(chunks.single.failure, AssistantFailure.badKey);
  });

  test('too many requests is reported as rate limiting', () async {
    final chunks = await collect(
      streamAssistantReply(
        client: _client((_) async => _sse(const [], status: 429)),
        config: config,
        history: const [],
        question: 'سؤال',
      ),
    );
    expect(chunks.single.failure, AssistantFailure.rateLimited);
  });

  test('a broken connection is reported, not thrown', () async {
    final chunks = await collect(
      streamAssistantReply(
        client: _client((_) async => throw const SocketExceptionStub()),
        config: config,
        history: const [],
        question: 'سؤال',
      ),
    );
    expect(chunks.single.failure, AssistantFailure.disconnected);
  });

  test('a stream that breaks midway keeps what arrived and says so', () async {
    final controller = StreamController<List<int>>();
    final stream = streamAssistantReply(
      client: _client((_) async => http.StreamedResponse(controller.stream, 200)),
      config: config,
      history: const [],
      question: 'سؤال',
    );
    final chunks = <AssistantChunk>[];
    final done = stream.listen(chunks.add).asFuture<void>();
    controller.add(utf8.encode('data: ${_delta('نصف ')}' '\n'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    controller.addError(StateError('connection lost'));
    await controller.close();
    await done;

    expect(chunks.map((c) => c.text).join(), 'نصف ');
    expect(chunks.last.failure, AssistantFailure.disconnected);
  });

  test('an empty stream is reported as a provider problem', () async {
    final chunks = await collect(
      streamAssistantReply(
        client: _client((_) async => _sse(const [])),
        config: config,
        history: const [],
        question: 'سؤال',
      ),
    );
    expect(chunks.single.failure, AssistantFailure.provider);
  });
}

class SocketExceptionStub implements Exception {
  const SocketExceptionStub();
}
