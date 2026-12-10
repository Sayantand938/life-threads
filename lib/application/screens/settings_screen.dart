import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../data/backup_file.dart';
import '../../domain/repositories/session_store.dart';
import '../theme/palette.dart';
import '../breakpoints.dart';
import '../widgets/no_scrollbar_behavior.dart';
import '../widgets/settings_back_button.dart';
import '../widgets/settings_ai_section.dart';
import '../widgets/settings_backup_actions.dart';
import '../widgets/settings_section.dart';
import '../widgets/theme_mode_picker.dart';
import '../widgets/theme_row.dart';

/// Settings: the appearance mode and the ten themes, and a backup that is one
/// JSON file.
///
/// The choice lives in a [ValueNotifier] owned by the app, so choosing one
/// repaints every window at once; the store is only where the choice is
/// remembered.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.sessions,
    required this.theme,
    super.key,
  });

  final SessionStore sessions;
  final ValueNotifier<ThemeChoice> theme;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  /// One backup action at a time; the dialogs are modal anyway, but the store
  /// must not be written twice from a double tap.
  bool _busy = false;

  void _persist(ThemeChoice choice) {
    widget.theme.value = choice;
    widget.sessions.setSetting(SessionStore.themeKey, choice.preset.name);
    widget.sessions.setSetting(SessionStore.themeModeKey, choice.mode.name);
    setState(() {});
  }

  /// A row is an exact look, so picking one pins the mode to its brightness:
  /// a dark row leaves System, a light row leaves Dark.
  void _choose(ThemePreset preset) {
    if (_busy) return;
    _persist(
      ThemeChoice(
        preset: preset,
        mode: preset.dark ? ThemeMode.dark : ThemeMode.light,
      ),
    );
  }

  /// A mode flips within the family: Dark under Sage paints Grove, System
  /// picks whichever variant the OS is using right now.
  void _chooseMode(ThemeMode mode) {
    if (_busy) return;
    _persist(widget.theme.value.copyWith(mode: mode));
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
      widget.theme.value = ThemeChoice.restore(
        widget.sessions.setting(SessionStore.themeKey),
        widget.sessions.setting(SessionStore.themeModeKey),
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
    final narrow = context.isNarrow;
    return Scaffold(
      body: ScrollConfiguration(
        // Material hangs a scrollbar on every desktop scroll view; the design
        // draws none, so the page stays bare.
        behavior: const NoScrollbarBehavior(),
        child: SafeArea(
          // No app bar: the design floats a back button over the page and lets
          // the content sit in a centred column.
          child: Stack(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppConfig.settingsMaxWidth,
                  ),
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      AppConfig.settingsPagePadX,
                      narrow
                          ? AppConfig.settingsTopPaddingNarrow
                          : AppConfig.settingsTopPadding,
                      AppConfig.settingsPagePadX,
                      AppConfig.settingsBottomPadding,
                    ),
                    children: [
                      SettingsSection(
                        title: AppConfig.modeSectionTitle,
                        hint: AppConfig.modeSectionHint,
                        child: ThemeModePicker(
                          mode: widget.theme.value.mode,
                          onChanged: _chooseMode,
                        ),
                      ),
                      const SizedBox(height: AppConfig.settingsBlockGap),
                      SettingsSection(
                        title: AppConfig.themeSectionTitle,
                        hint: AppConfig.themeSectionHint,
                        child: Column(
                          children: [
                            for (final preset in ThemePreset.displayOrder)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppConfig.themeRowGap,
                                ),
                                child: ThemeRow(
                                  preset: preset,
                                  // The tick sits on what is actually
                                  // painted: under System in a dark OS, that
                                  // is the family's dark variant.
                                  selected:
                                      preset ==
                                      widget.theme.value.effectiveFor(
                                        MediaQuery.platformBrightnessOf(
                                          context,
                                        ),
                                      ),
                                  onTap: _busy ? null : () => _choose(preset),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConfig.settingsBlockGap),
                      SettingsSection(
                        title: AppConfig.aiSectionTitle,
                        hint: AppConfig.aiSectionHint,
                        child: SettingsAiSection(
                          sessions: widget.sessions,
                          tell: _tell,
                        ),
                      ),
                      const SizedBox(height: AppConfig.settingsBlockGap),
                      SettingsSection(
                        title: AppConfig.backupSectionTitle,
                        hint: AppConfig.backupSectionHint,
                        child: SettingsBackupActions(
                          narrow: narrow,
                          busy: _busy,
                          onExport: _export,
                          onImport: _import,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: EdgeInsets.only(
                    top: narrow
                        ? AppConfig.narrowInset
                        : AppConfig.floatingInset,
                    left: narrow
                        ? AppConfig.narrowInset
                        : AppConfig.floatingInset + 8,
                  ),
                  child: const SettingsBackButton(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
