/// The AI Agent's settings: any OpenAI-compatible chat-completions
/// endpoint (OpenAI itself, OpenRouter, Groq, a local Ollama/LM Studio, …)
/// plus how this device talks to it.
///
/// The values live in the settings store beside the theme, under the
/// `ai_` keys below. They are device-local by nature — an endpoint and a
/// key — so the backup leaves every `ai_` row out (see
/// `database_backup.dart` in the application layer).
class AiConfig {
  const AiConfig({
    this.enabled = false,
    this.baseUrl = defaultBaseUrl,
    this.apiKey = '',
    this.model = defaultModel,
    this.temperature = defaultTemperature,
    this.timeoutSeconds = defaultTimeoutSeconds,
    this.extraInstruction = '',
  });

  static const defaultBaseUrl = 'https://api.openai.com/v1';
  static const defaultModel = 'gpt-4o-mini';
  static const defaultTemperature = 0.2;
  static const defaultTimeoutSeconds = 60;

  /// The hosted NVIDIA NIM catalog preset (build.nvidia.com): the same
  /// OpenAI-compatible shape at NVIDIA's own address, key from there.
  static const nvidiaBaseUrl = 'https://integrate.api.nvidia.com/v1';
  static const nvidiaModel = 'nvidia/nemotron-3.5-super-vl-120b-a12b';

  /// Settings keys, beside the theme's in `SessionStore`.
  static const enabledKey = 'ai_enabled';
  static const baseUrlKey = 'ai_base_url';
  static const apiKeyKey = 'ai_api_key';
  static const modelKey = 'ai_model';
  static const temperatureKey = 'ai_temperature';
  static const timeoutKey = 'ai_timeout_seconds';
  static const extraInstructionKey = 'ai_extra_instruction';

  /// Reads the settings back. Anything absent or unreadable falls back to
  /// the default, so a hand-edited row cannot leave the agent broken.
  factory AiConfig.fromSettings(String? Function(String key) setting) {
    final temperature = double.tryParse(setting(temperatureKey) ?? '');
    final timeout = int.tryParse(setting(timeoutKey) ?? '');
    return AiConfig(
      enabled: setting(enabledKey) == 'true',
      baseUrl: _or(setting(baseUrlKey), defaultBaseUrl),
      apiKey: setting(apiKeyKey) ?? '',
      model: _or(setting(modelKey), defaultModel),
      temperature: temperature == null
          ? defaultTemperature
          : temperature.clamp(0, 2).toDouble(),
      timeoutSeconds: timeout == null
          ? defaultTimeoutSeconds
          : timeout.clamp(5, 300),
      extraInstruction: setting(extraInstructionKey) ?? '',
    );
  }

  final bool enabled;
  final String baseUrl;
  final String apiKey;
  final String model;
  final double temperature;
  final int timeoutSeconds;

  /// The user's own standing instruction, appended to the system prompt —
  /// "always tag food expenses #food", that kind of thing.
  final String extraInstruction;

  AiConfig copyWith({
    bool? enabled,
    String? baseUrl,
    String? apiKey,
    String? model,
    double? temperature,
    int? timeoutSeconds,
    String? extraInstruction,
  }) => AiConfig(
    enabled: enabled ?? this.enabled,
    baseUrl: baseUrl ?? this.baseUrl,
    apiKey: apiKey ?? this.apiKey,
    model: model ?? this.model,
    temperature: temperature ?? this.temperature,
    timeoutSeconds: timeoutSeconds ?? this.timeoutSeconds,
    extraInstruction: extraInstruction ?? this.extraInstruction,
  );

  /// Writes every value back, one setting per key.
  void saveTo(void Function(String key, String value) setSetting) {
    setSetting(enabledKey, enabled.toString());
    setSetting(baseUrlKey, baseUrl.trim());
    setSetting(apiKeyKey, apiKey);
    setSetting(modelKey, model.trim());
    setSetting(temperatureKey, temperature.toString());
    setSetting(timeoutKey, timeoutSeconds.toString());
    setSetting(extraInstructionKey, extraInstruction);
  }

  /// Whether this is the NVIDIA Nemotron preset model above. Its chat
  /// template accepts `chat_template_kwargs: {enable_thinking: false}` —
  /// NVIDIA's own example sends it, and the client follows suit (see
  /// `openai_compatible_client.dart`): a reasoning trace is latency and
  /// tokens spent before the JSON plan this agent actually reads.
  bool get isNvidiaNemotronSuperVl => model.trim() == nvidiaModel;

  /// A loopback endpoint (Ollama, LM Studio) needs no key.
  bool get _isLocal {
    final host = Uri.tryParse(baseUrl)?.host.toLowerCase() ?? '';
    return host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '::1' ||
        host.endsWith('.local');
  }

  /// Why the agent cannot answer yet, or null when it can. One sentence a
  /// user can act on, shown in chat instead of a failed call.
  String? get problem {
    if (!enabled) {
      return 'The AI Agent is turned off. Turn it on in Settings → AI Agent.';
    }
    final uri = Uri.tryParse(baseUrl.trim());
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return 'The AI base URL is not usable ("$baseUrl"). '
          'Settings → AI Agent shows the shape to use.';
    }
    if (model.trim().isEmpty) {
      return 'No AI model is set. Settings → AI Agent has the Model field.';
    }
    if (apiKey.trim().isEmpty && !_isLocal) {
      return 'No API key is set, and "$baseUrl" is not a local endpoint. '
          'Settings → AI Agent has the API key field.';
    }
    return null;
  }

  bool get isUsable => problem == null;

  static String _or(String? value, String fallback) =>
      (value == null || value.trim().isEmpty) ? fallback : value;
}
