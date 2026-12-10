import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../domain/entities/ai_config.dart';
import '../../domain/repositories/session_store.dart';
import '../../domain/services/ai_client.dart';
import '../data/openai_compatible_client.dart';
import '../theme/app_icons.dart';
import '../theme/palette.dart';
import 'settings_action_button.dart';

/// (name, base URL, model) for the one-tap provider presets. Picking one
/// only fills the fields — every value stays editable, and a preset
/// with an empty model (LM Studio) leaves the Model field as it was,
/// because the model is whichever one is loaded there.
const _presets = [
  ('OpenAI', 'https://api.openai.com/v1', 'gpt-4o-mini'),
  ('OpenRouter', 'https://openrouter.ai/api/v1', 'openai/gpt-4o-mini'),
  ('Groq', 'https://api.groq.com/openai/v1', 'llama-3.3-70b-versatile'),
  ('DeepSeek', 'https://api.deepseek.com/v1', 'deepseek-chat'),
  ('Ollama', 'http://localhost:11434/v1', 'llama3.1'),
  ('LM Studio', 'http://localhost:1234/v1', ''),
  // NVIDIA's hosted NIM catalog (build.nvidia.com): NVIDIA serves the
  // model itself, so base URL, model and key are all known up front —
  // the preset fills the first two and the user pastes their key.
  ('NVIDIA NIM', AiConfig.nvidiaBaseUrl, AiConfig.nvidiaModel),
  // A local NVIDIA NIM container (`docker run … --port 8000:8000
  // nvcr.io/nim/meta/llama-3.1-8b-instruct:latest`) serves the same
  // OpenAI-compatible /v1 shape on port 8000; the model is whichever
  // NIM image is running, so the field keeps what the user typed.
  ('NVIDIA NIM (local)', 'http://localhost:8000/v1', ''),
];

/// The AI Agent's whole configuration: on/off, provider presets, the
/// OpenAI-compatible endpoint (base URL, key, model), how the calls
/// behave (temperature, timeout), a standing extra instruction, and a
/// connection test.
///
/// Every field writes through to the settings store as it changes, like
/// the theme does — there is no Save button to forget. The key is stored
/// on this device only and is left out of backup exports.
class SettingsAiSection extends StatefulWidget {
  const SettingsAiSection({
    required this.sessions,
    required this.tell,
    super.key,
  });

  final SessionStore sessions;

  /// Reports the connection test's outcome (the screen's snackbar).
  final ValueChanged<String> tell;

  @override
  State<SettingsAiSection> createState() => _SettingsAiSectionState();
}

class _SettingsAiSectionState extends State<SettingsAiSection> {
  late bool _enabled;
  late double _temperature;
  bool _showKey = false;
  bool _testing = false;

  final _baseUrl = TextEditingController();
  final _model = TextEditingController();
  final _apiKey = TextEditingController();
  final _timeout = TextEditingController();
  final _extra = TextEditingController();

  @override
  void initState() {
    super.initState();
    final config = AiConfig.fromSettings(widget.sessions.setting);
    _enabled = config.enabled;
    _temperature = config.temperature;
    _baseUrl.text = config.baseUrl;
    _model.text = config.model;
    _apiKey.text = config.apiKey;
    _timeout.text = config.timeoutSeconds.toString();
    _extra.text = config.extraInstruction;
  }

  @override
  void dispose() {
    _baseUrl.dispose();
    _model.dispose();
    _apiKey.dispose();
    _timeout.dispose();
    _extra.dispose();
    super.dispose();
  }

  void _save(String key, String value) =>
      widget.sessions.setSetting(key, value);

  /// The configuration exactly as the fields spell it right now — what
  /// the connection test should try, saved or not.
  AiConfig _current() => AiConfig(
    enabled: _enabled,
    baseUrl: _baseUrl.text,
    apiKey: _apiKey.text,
    model: _model.text,
    temperature: _temperature,
    timeoutSeconds:
        (int.tryParse(_timeout.text.trim()) ?? AiConfig.defaultTimeoutSeconds)
            .clamp(5, 300),
    extraInstruction: _extra.text,
  );

  void _applyPreset((String, String, String) preset) {
    final (_, baseUrl, model) = preset;
    setState(() {
      _baseUrl.text = baseUrl;
      if (model.isNotEmpty) _model.text = model;
    });
    _save(AiConfig.baseUrlKey, baseUrl);
    if (model.isNotEmpty) _save(AiConfig.modelKey, model);
  }

  Future<void> _testConnection() async {
    if (_testing) return;
    setState(() => _testing = true);
    final config = _current();
    try {
      final models = await OpenAiCompatibleClient(config).listModels();
      if (!mounted) return;
      final model = config.model.trim();
      final at = config.baseUrl.trim();
      if (models.isNotEmpty && model.isNotEmpty && !models.contains(model)) {
        widget.tell(
          'Connected to $at — but "$model" is not in its model list '
          '(${models.length} available, e.g. ${models.first}).',
        );
      } else if (models.isEmpty) {
        widget.tell('Connected to $at (the endpoint lists no models).');
      } else {
        widget.tell('Connected to $at — "$model" is available.');
      }
    } on AiException catch (error) {
      if (mounted) widget.tell('AI connection failed: ${error.message}');
    } catch (error) {
      if (mounted) widget.tell('AI connection failed: $error');
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Widget _field({
    required Key key,
    required String label,
    required String hint,
    required TextEditingController controller,
    required ValueChanged<String> onChanged,
    TextInputType? keyboardType,
    int maxLines = 1,
    bool obscureText = false,
    Widget? suffix,
  }) {
    final palette = Palette.of(context);
    return TextField(
      key: key,
      controller: controller,
      onChanged: onChanged,
      keyboardType: keyboardType,
      maxLines: maxLines,
      obscureText: obscureText,
      style: Theme.of(context).textTheme.bodyLarge,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        isDense: true,
        contentPadding: const EdgeInsets.all(AppConfig.aiFieldPad),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConfig.tileRadius),
          borderSide: BorderSide(color: palette.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConfig.tileRadius),
          borderSide: BorderSide(color: palette.line),
        ),
        suffixIcon: suffix,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = Palette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                AppConfig.aiEnabledLabel,
                style: theme.textTheme.bodyLarge,
              ),
            ),
            Switch(
              key: const ValueKey('aiEnabledSwitch'),
              value: _enabled,
              onChanged: (value) {
                setState(() => _enabled = value);
                _save(AiConfig.enabledKey, value.toString());
              },
            ),
          ],
        ),
        const SizedBox(height: AppConfig.aiFieldGap),
        Text(
          AppConfig.aiPresetLabel,
          style: theme.textTheme.bodyMedium?.copyWith(color: palette.muted),
        ),
        const SizedBox(height: AppConfig.tightGap),
        Wrap(
          spacing: AppConfig.tightGap,
          runSpacing: AppConfig.actionGap,
          children: [
            for (final preset in _presets)
              ActionChip(
                label: Text(preset.$1),
                onPressed: () => _applyPreset(preset),
              ),
          ],
        ),
        const SizedBox(height: AppConfig.aiFieldGap),
        _field(
          key: const ValueKey('aiBaseUrlField'),
          label: AppConfig.aiBaseUrlLabel,
          hint: AppConfig.aiBaseUrlHint,
          controller: _baseUrl,
          onChanged: (v) => _save(AiConfig.baseUrlKey, v),
        ),
        const SizedBox(height: AppConfig.aiFieldGap),
        _field(
          key: const ValueKey('aiModelField'),
          label: AppConfig.aiModelLabel,
          hint: AppConfig.aiModelHint,
          controller: _model,
          onChanged: (v) => _save(AiConfig.modelKey, v),
        ),
        const SizedBox(height: AppConfig.aiFieldGap),
        _field(
          key: const ValueKey('aiApiKeyField'),
          label: AppConfig.aiApiKeyLabel,
          hint: AppConfig.aiApiKeyHint,
          controller: _apiKey,
          obscureText: !_showKey,
          onChanged: (v) => _save(AiConfig.apiKeyKey, v),
          suffix: IconButton(
            tooltip: _showKey
                ? AppConfig.aiHideKeyTooltip
                : AppConfig.aiShowKeyTooltip,
            icon: Icon(_showKey ? AppIcons.hideKey : AppIcons.showKey),
            onPressed: () => setState(() => _showKey = !_showKey),
          ),
        ),
        const SizedBox(height: AppConfig.gutter),
        Row(
          children: [
            Text(
              AppConfig.aiTemperatureLabel,
              style: theme.textTheme.bodyLarge,
            ),
            const Spacer(),
            Text(
              _temperature.toStringAsFixed(1),
              style: theme.textTheme.bodyLarge?.copyWith(color: palette.muted),
            ),
          ],
        ),
        Slider(
          value: _temperature,
          min: 0,
          max: 2,
          divisions: 20,
          onChanged: (value) {
            setState(() => _temperature = value);
            _save(AiConfig.temperatureKey, value.toString());
          },
        ),
        _field(
          key: const ValueKey('aiTimeoutField'),
          label: AppConfig.aiTimeoutLabel,
          hint: AiConfig.defaultTimeoutSeconds.toString(),
          controller: _timeout,
          keyboardType: TextInputType.number,
          onChanged: (v) {
            final seconds = int.tryParse(v.trim());
            if (seconds != null) {
              _save(AiConfig.timeoutKey, seconds.clamp(5, 300).toString());
            }
          },
        ),
        const SizedBox(height: AppConfig.aiFieldGap),
        _field(
          key: const ValueKey('aiExtraField'),
          label: AppConfig.aiExtraLabel,
          hint: AppConfig.aiExtraHint,
          controller: _extra,
          maxLines: 3,
          onChanged: (v) => _save(AiConfig.extraInstructionKey, v),
        ),
        const SizedBox(height: AppConfig.gutter),
        SettingsActionButton(
          label: _testing ? AppConfig.aiTestingLabel : AppConfig.aiTestLabel,
          icon: AppIcons.testConnection,
          primary: true,
          onPressed: _testing ? null : _testConnection,
        ),
        const SizedBox(height: AppConfig.aiFieldGap),
        Text(
          AppConfig.aiPrivacyNote,
          style: theme.textTheme.bodyMedium?.copyWith(color: palette.muted),
        ),
      ],
    );
  }
}
