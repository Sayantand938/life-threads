import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../domain/entities/ai_config.dart';
import '../../domain/services/ai_client.dart';

/// The [AiClient] every OpenAI-compatible endpoint speaks: `POST
/// {baseUrl}/chat/completions` in, `choices[0].message.content` out,
/// with `GET {baseUrl}/models` for the connection test.
///
/// That one wire shape is OpenAI's, and OpenRouter, Groq, DeepSeek,
/// NVIDIA's hosted NIM catalog (`integrate.api.nvidia.com`), Ollama
/// (`http://localhost:11434/v1`), LM Studio and friends all implement
/// it — so the endpoint, key and model in Settings are the only
/// difference between providers, with one exception: NVIDIA's
/// Nemotron Super VL model is a reasoning model whose chat template
/// takes `enable_thinking`, and NVIDIA's own example turns it off, so
/// [complete] does the same for that model alone. Plain `dart:io`, no
/// package: the app already ships on desktop and phone, where it
/// works as-is.
///
/// Failures become [AiException]s carrying the provider's own error
/// message where there is one, so the chat reply can say what to fix.
class OpenAiCompatibleClient implements AiClient {
  OpenAiCompatibleClient(this.config, {HttpClient Function()? httpClientFor})
    : _httpClientFor = httpClientFor ?? HttpClient.new;

  final AiConfig config;
  final HttpClient Function() _httpClientFor;

  /// The endpoint with any trailing slash or already-typed suffix
  /// removed, so `[base]/chat/completions` never doubles up when the
  /// user pastes the full address from a provider's docs.
  String get _base {
    var url = config.baseUrl.trim();
    for (final suffix in const ['/chat/completions', '/models']) {
      if (url.endsWith(suffix)) {
        url = url.substring(0, url.length - suffix.length);
      }
    }
    return url.replaceFirst(RegExp(r'/+$'), '');
  }

  Uri _endpoint(String path) => Uri.parse('$_base$path');

  Duration get _timeout => Duration(seconds: config.timeoutSeconds);

  @override
  Future<String> complete({
    required String system,
    required String user,
  }) async {
    final payload = <String, Object?>{
      'model': config.model.trim(),
      'messages': [
        {'role': 'system', 'content': system},
        {'role': 'user', 'content': user},
      ],
      'temperature': config.temperature,
    };
    if (config.isNvidiaNemotronSuperVl) {
      // No reasoning trace: `complete` returns message.content, and a
      // thinking model's tokens would go there first — slower, and at
      // a token cap the JSON plan might never arrive at all.
      payload['chat_template_kwargs'] = {'enable_thinking': false};
    }
    final body = await _send('POST', '/chat/completions', jsonEncode(payload));

    final decoded = _decode(body);
    final choices = decoded['choices'];
    if (choices is List && choices.isNotEmpty && choices.first is Map) {
      final message = (choices.first as Map)['message'];
      if (message is Map) {
        final content = message['content'];
        if (content is String && content.trim().isNotEmpty) return content;
        if (content is List) {
          // Some compatible endpoints return content parts, not a string.
          final text = content
              .whereType<Map>()
              .map((part) => part['text'])
              .whereType<String>()
              .join('\n');
          if (text.trim().isNotEmpty) return text;
        }
      }
    }
    throw const AiException(
      'the endpoint answered without any text. Check the model in '
      'Settings → AI Agent.',
    );
  }

  @override
  Future<List<String>> listModels() async {
    final body = await _send('GET', '/models', null);
    final data = _decode(body)['data'];
    if (data is! List) return const [];
    return [
      for (final item in data)
        if (item is Map && item['id'] is String) item['id'] as String,
    ];
  }

  /// One round trip: on a 2xx the body, on anything else the provider's
  /// own error sentence (or a trimmed slice of the body when it has no
  /// JSON error to offer).
  Future<String> _send(String method, String path, String? payload) async {
    final client = _httpClientFor()
      ..connectionTimeout = _timeout
      ..autoUncompress = true;
    try {
      final request = await client
          .openUrl(method, _endpoint(path))
          .timeout(_timeout);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (config.apiKey.trim().isNotEmpty) {
        request.headers.set(
          HttpHeaders.authorizationHeader,
          'Bearer ${config.apiKey.trim()}',
        );
      }
      if (payload != null) {
        request.headers.set(
          HttpHeaders.contentTypeHeader,
          'application/json; charset=utf-8',
        );
        // Bytes, not the string: HttpClientRequest.write(String) encodes
        // as latin1 unless told otherwise, and an unencodable character
        // (an em dash in the system prompt will do it) throws — with the
        // whole payload riding along in the error's text. A known length
        // besides: several compatible servers read Content-Length and
        // nothing else, and a chunked upload answered early can abort
        // the write outright.
        final bytes = utf8.encode(payload);
        request.contentLength = bytes.length;
        request.add(bytes);
      }
      final response = await request.close().timeout(_timeout);
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(_timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AiException(_errorSentence(response.statusCode, body));
      }
      return body;
    } on AiException {
      rethrow;
    } on TimeoutException {
      throw AiException(
        'timed out after ${config.timeoutSeconds}s talking to $_base. '
        'Check the address (and that a local server is running there).',
      );
    } on SocketException catch (error) {
      throw AiException(
        'could not reach $_base (${error.osError?.message ?? 'connection failed'}). '
        'Check Settings → AI Agent.',
      );
    } on FormatException catch (error) {
      throw AiException(
        'the endpoint sent back text I could not read: ${error.message}',
      );
    } finally {
      client.close(force: true);
    }
  }

  Map<String, Object?> _decode(String body) {
    // A FormatException's printed form carries its source text — the
    // provider's raw answer, whatever it contains — so it is translated
    // here into a sentence that shows the user none of it.
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      throw const AiException(
        'the endpoint sent back text I could not read (it was not JSON).',
      );
    }
    if (decoded is! Map) {
      throw const AiException(
        'the endpoint sent back text I could not read (it was not a JSON object).',
      );
    }
    return decoded.cast<String, Object?>();
  }

  /// "HTTP 401: Incorrect API key provided…" — the provider's words,
  /// trimmed to one readable line.
  String _errorSentence(int status, String body) {
    var detail = '';
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['error'] is Map) {
        final message = (decoded['error'] as Map)['message'];
        if (message is String) detail = message;
      }
    } on FormatException {
      detail = body.trim().replaceAll(RegExp(r'\s+'), ' ');
    }
    if (detail.length > 220) detail = '${detail.substring(0, 217)}…';
    return detail.isEmpty
        ? 'HTTP $status from $_base.'
        : 'HTTP $status: $detail';
  }
}
