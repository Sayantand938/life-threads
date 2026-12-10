import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_threads/life_threads.dart';

/// What the loopback server saw, per request.
class _Seen {
  String method = '';
  String path = '';
  String? authorization;
  int? contentLength;
  String? transferEncoding;
  Map<String, Object?> body = const {};
}

/// A tiny OpenAI-compatible endpoint on a loopback port: it records each
/// request and answers the way the real providers do — including a 401
/// with the provider's own error wording when the key is "bad".
Future<(HttpServer, _Seen)> _serve() async {
  final seen = _Seen();
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    seen.method = request.method;
    seen.path = request.uri.path;
    seen.authorization = request.headers.value(HttpHeaders.authorizationHeader);
    seen.contentLength = request.contentLength;
    seen.transferEncoding = request.headers.value(
      HttpHeaders.transferEncodingHeader,
    );
    final text = await utf8.decoder.bind(request).join();
    seen.body = text.isEmpty
        ? const {}
        : (jsonDecode(text) as Map).cast<String, Object?>();

    request.response.headers.contentType = ContentType.json;
    if (seen.authorization == 'Bearer garbage') {
      request.response.write('this is not json {{{');
    } else if (seen.authorization == 'Bearer bad') {
      request.response.statusCode = 401;
      request.response.write(
        jsonEncode({
          'error': {'message': 'Incorrect API key provided'},
        }),
      );
    } else if (seen.path.endsWith('/models')) {
      request.response.write(
        jsonEncode({
          'data': [
            {'id': 'test-model'},
            {'id': 'other-model'},
          ],
        }),
      );
    } else {
      request.response.write(
        jsonEncode({
          'choices': [
            {
              'message': {'content': '{"commands":[],"reply":"hi"}'},
            },
          ],
        }),
      );
    }
    await request.response.close();
  });
  return (server, seen);
}

void main() {
  // flutter_test swaps in a mock HttpClient that answers 400 to
  // everything; these tests talk to a real loopback server, so the real
  // client has to be let through.
  late HttpOverrides? previous;

  setUp(() {
    previous = HttpOverrides.current;
    HttpOverrides.global = null;
  });

  tearDown(() {
    HttpOverrides.global = previous;
  });

  test('posts a chat completion and reads the message back', () async {
    final (server, seen) = await _serve();
    addTearDown(() => server.close(force: true));

    final client = OpenAiCompatibleClient(
      AiConfig(
        enabled: true,
        // a trailing slash, as pasted from provider docs, must not double
        baseUrl: 'http://127.0.0.1:${server.port}/v1/',
        apiKey: 'sk-test',
        model: 'test-model',
      ),
    );

    final answer = await client.complete(system: 'SYS', user: 'hello');

    expect(answer, '{"commands":[],"reply":"hi"}');
    expect(seen.method, 'POST');
    // a known length, not chunked — simple compatible servers (a local
    // NIM among them) read Content-Length and can choke on chunked uploads
    expect(seen.transferEncoding, isNull);
    expect(seen.contentLength, greaterThan(0));
    expect(seen.path, '/v1/chat/completions');
    expect(seen.authorization, 'Bearer sk-test');
    expect(seen.body['model'], 'test-model');
    expect(seen.body['messages'], [
      {'role': 'system', 'content': 'SYS'},
      {'role': 'user', 'content': 'hello'},
    ]);
    // the thinking-off knob is NVIDIA Nemotron's alone: a generic
    // provider never sees a field it did not ask for
    expect(seen.body.containsKey('chat_template_kwargs'), isFalse);
  });

  test(
    'the NVIDIA Nemotron model is told to skip its reasoning trace',
    () async {
      final (server, seen) = await _serve();
      addTearDown(() => server.close(force: true));

      final client = OpenAiCompatibleClient(
        AiConfig(
          enabled: true,
          // the loopback stands in for integrate.api.nvidia.com; the
          // switch is the model, not the host
          baseUrl: 'http://127.0.0.1:${server.port}/v1',
          apiKey: 'nvapi-test',
          model: AiConfig.nvidiaModel,
        ),
      );

      final answer = await client.complete(system: 'SYS', user: 'hello');

      expect(answer, '{"commands":[],"reply":"hi"}');
      expect(seen.body['model'], AiConfig.nvidiaModel);
      expect(seen.body['chat_template_kwargs'], {'enable_thinking': false});
    },
  );

  test(
    'non-latin1 text goes out as utf8 bytes, not a latin1 failure',
    () async {
      final (server, seen) = await _serve();
      addTearDown(() => server.close(force: true));

      final client = OpenAiCompatibleClient(
        AiConfig(
          enabled: true,
          baseUrl: 'http://127.0.0.1:${server.port}/v1',
          apiKey: 'sk-test',
          model: 'test-model',
        ),
      );

      // the real system prompt is full of these: em dashes, arrows, ₹
      final answer = await client.complete(
        system: 'Rules — dash ₹ arrow → ellipsis …',
        user: 'spent ₹250 — café',
      );

      expect(answer, contains('commands'));
      expect(seen.body['messages'], [
        {'role': 'system', 'content': 'Rules — dash ₹ arrow → ellipsis …'},
        {'role': 'user', 'content': 'spent ₹250 — café'},
      ]);
    },
  );

  test('lists models for the connection test', () async {
    final (server, seen) = await _serve();
    addTearDown(() => server.close(force: true));

    final client = OpenAiCompatibleClient(
      AiConfig(
        enabled: true,
        // even with the suffix already typed, the path must not double up
        baseUrl: 'http://127.0.0.1:${server.port}/v1/models',
        apiKey: 'sk-test',
        model: 'test-model',
      ),
    );

    expect(await client.listModels(), ['test-model', 'other-model']);
    expect(seen.method, 'GET');
    expect(seen.path, '/v1/models');
  });

  test('a provider error surfaces in the provider\'s own words', () async {
    final (server, _) = await _serve();
    addTearDown(() => server.close(force: true));

    final client = OpenAiCompatibleClient(
      AiConfig(
        enabled: true,
        baseUrl: 'http://127.0.0.1:${server.port}/v1',
        apiKey: 'bad',
        model: 'test-model',
      ),
    );

    await expectLater(
      client.complete(system: 'S', user: 'U'),
      throwsA(
        isA<AiException>().having(
          (e) => e.message,
          'message',
          allOf(contains('401'), contains('Incorrect API key')),
        ),
      ),
    );
  });

  test('a non-JSON answer becomes a sentence, never the raw body', () async {
    final (server, _) = await _serve();
    addTearDown(() => server.close(force: true));

    final client = OpenAiCompatibleClient(
      AiConfig(
        enabled: true,
        baseUrl: 'http://127.0.0.1:${server.port}/v1',
        apiKey: 'garbage',
        model: 'test-model',
      ),
    );

    await expectLater(
      client.complete(system: 'S', user: 'U'),
      throwsA(
        isA<AiException>().having(
          (e) => e.message,
          'message',
          allOf(
            contains('could not read'),
            isNot(contains('this is not json')),
          ),
        ),
      ),
    );
  });

  test('an unreachable endpoint says where it could not reach', () async {
    // Bind then release a port so nothing is listening on it.
    final probe = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = probe.port;
    await probe.close(force: true);

    final client = OpenAiCompatibleClient(
      AiConfig(
        enabled: true,
        baseUrl: 'http://127.0.0.1:$port/v1',
        apiKey: 'sk-test',
        model: 'test-model',
        timeoutSeconds: 5,
      ),
    );

    await expectLater(
      client.listModels(),
      throwsA(
        isA<AiException>().having(
          (e) => e.message,
          'message',
          contains('could not reach'),
        ),
      ),
    );
  });
}
