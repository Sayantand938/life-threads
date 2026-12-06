import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../data/backup_file.dart';
import '../data/session_store.dart';
import '../theme/palette.dart';

/// Settings: the five themes, and a backup that is one JSON file.
///
/// The theme lives in a [ValueNotifier] owned by the app, so choosing one
/// repaints every window at once; the store is only where the choice is
/// remembered.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.sessions,
    required this.theme,
    super.key,
  });

  final SessionStore sessions;
  final ValueNotifier<ThemePreset> theme;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  /// One backup action at a time; the dialogs are modal anyway, but the store
  /// must not be written twice from a double tap.
  bool _busy = false;

  void _choose(ThemePreset preset) {
    widget.theme.value = preset;
    widget.sessions.setSetting(SessionStore.themeKey, preset.name);
    setState(() {});
  }

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final file = await writeBackup(
        widget.sessions.backup(),
        backupName(DateTime.now()),
      );
      if (file == null) return; // cancelled
      _tell(
        file.picked
            ? 'Backup saved to ${file.path}'
            : 'No file dialog on this platform; saved to ${file.path}',
      );
    } catch (error) {
      _tell('Could not write the backup: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    final String? text;
    try {
      text = await readBackup();
    } catch (error) {
      _tell('Could not read that file: $error');
      return;
    }
    if (text == null || !mounted) return;

    final replace = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppConfig.replaceTitle),
        content: const Text(AppConfig.replaceBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppConfig.cancelLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(AppConfig.replaceLabel),
          ),
        ],
      ),
    );
    if (replace != true || !mounted) return;

    setState(() => _busy = true);
    try {
      final counts = widget.sessions.restore(text);
      final rows = counts.values.fold<int>(0, (sum, count) => sum + count);
      // The backup carried the theme too: apply it rather than leave the app
      // painting a theme it no longer has stored.
      widget.theme.value = ThemePreset.named(
        widget.sessions.setting(SessionStore.themeKey),
      );
      _tell('Imported $rows rows.');
    } on FormatException catch (error) {
      _tell('Not a usable backup: ${error.message}');
    } catch (error) {
      _tell('Import failed, nothing changed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _tell(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppConfig.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppConfig.gutter,
          AppConfig.bubbleGap * 2,
          AppConfig.gutter,
          AppConfig.gutter,
        ),
        children: [
          const _Section(
            title: AppConfig.themeSectionTitle,
            hint: AppConfig.themeSectionHint,
          ),
          for (final preset in ThemePreset.values)
            _ThemeTile(
              preset: preset,
              selected: widget.theme.value == preset,
              onTap: _busy ? null : () => _choose(preset),
            ),
          const SizedBox(height: AppConfig.gutter),
          const _Section(
            title: AppConfig.backupSectionTitle,
            hint: AppConfig.backupSectionHint,
          ),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _busy ? null : _export,
                  icon: const Icon(AppConfig.exportIcon),
                  label: const Text(AppConfig.exportLabel),
                ),
              ),
              const SizedBox(width: AppConfig.inlineGap),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _import,
                  icon: const Icon(AppConfig.importIcon),
                  label: const Text(AppConfig.importLabel),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.hint});

  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppConfig.cardGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: theme.textTheme.labelLarge?.copyWith(
              fontSize: AppConfig.sectionLabelSize,
              fontWeight: FontWeight.w600,
              letterSpacing: AppConfig.sectionLabelSpacing,
              color: palette.muted,
            ),
          ),
          const SizedBox(height: AppConfig.tightGap),
          Text(hint, style: theme.textTheme.labelLarge),
        ],
      ),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final ThemePreset preset;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppConfig.tightGap),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConfig.tileRadius),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConfig.cardPadding,
            vertical: AppConfig.bubblePadding,
          ),
          decoration: BoxDecoration(
            color: selected ? palette.accentWash : null,
            borderRadius: BorderRadius.circular(AppConfig.tileRadius),
            border: Border.all(
              color: selected ? palette.accent : palette.border,
              width: AppConfig.hairline,
            ),
          ),
          child: Row(
            children: [
              _Swatch(preset: preset),
              const SizedBox(width: AppConfig.inlineGap),
              Expanded(
                child: Text(
                  preset.label,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
              if (selected)
                Icon(
                  AppConfig.selectedIcon,
                  size: AppConfig.replyIconSize,
                  color: palette.accent,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A miniature of the preset: its page, its text tone as a bar, its accent.
class _Swatch extends StatelessWidget {
  const _Swatch({required this.preset});

  final ThemePreset preset;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppConfig.themeSwatchWidth,
      height: AppConfig.themeSwatchHeight,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: preset.page,
        borderRadius: BorderRadius.circular(AppConfig.swatchRadius),
        border: Border.all(color: preset.text.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          _dot(preset.text),
          const SizedBox(width: 3),
          _dot(preset.accent),
        ],
      ),
    );
  }

  static Widget _dot(Color color) => Container(
    width: AppConfig.themeSwatchDot,
    height: AppConfig.themeSwatchDot,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
