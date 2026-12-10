/// The contract the AI Agent talks over: one chat completion in, the
/// model's text out. The OpenAI-compatible HTTP implementation lives in
/// the application layer (`openai_compatible_client.dart`); the domain
/// only ever sees this, so no bot imports a network library.
///
/// Implementations throw [AiException] with a sentence written for the
/// user ("HTTP 401: Incorrect API key…"), never a stack trace — the
/// agent's reply shows it as-is.
abstract class AiClient {
  /// Completes one exchange: [system] is the standing instruction (the
  /// bots' help and the rules), [user] is what was typed in plain words.
  Future<String> complete({required String system, required String user});

  /// The model ids the endpoint advertises (`GET /models`), for the
  /// connection test in Settings. Empty when the endpoint lists none.
  Future<List<String>> listModels();
}

/// An AI call that failed in a way the user can fix — wrong key, wrong
/// model, endpoint unreachable. [message] is shown verbatim in chat.
class AiException implements Exception {
  const AiException(this.message);

  final String message;

  @override
  String toString() => message;
}
