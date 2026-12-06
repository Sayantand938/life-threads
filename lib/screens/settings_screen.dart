import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../data/backup_file.dart';
import '../data/session_store.dart';
import '../theme/palette.dart';
import '../widgets/glass_surface.dart';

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
    final narrow =
        MediaQuery.sizeOf(context).width < AppConfig.sidebarBreakpoint;
    return Scaffold(
      body: ScrollConfiguration(
        // Material hangs a scrollbar on every desktop scroll view; the design
        // draws none, so the page stays bare.
        behavior: const _NoScrollbar(),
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
                      AppConfig.gutter + 8,
                      narrow ? 84 : AppConfig.settingsTopPadding,
                      AppConfig.gutter + 8,
                      AppConfig.settingsBottomPadding,
                    ),
                    children: [
                      _Block(
                        title: AppConfig.themeSectionTitle,
                        hint: AppConfig.themeSectionHint,
                        child: Column(
                          children: [
                            for (final preset in ThemePreset.values)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppConfig.themeRowGap,
                                ),
                                child: _ThemeRow(
                                  preset: preset,
                                  selected: widget.theme.value == preset,
                                  onTap: _busy ? null : () => _choose(preset),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConfig.settingsBlockGap),
                      _Block(
                        title: AppConfig.backupSectionTitle,
                        hint: AppConfig.backupSectionHint,
                        child: narrow
                            ? Column(
                                children: [
                                  _Action(
                                    label: AppConfig.exportLabel,
                                    icon: AppConfig.exportIcon,
                                    primary: true,
                                    onPressed: _busy ? null : _export,
                                  ),
                                  const SizedBox(height: AppConfig.actionGap),
                                  _Action(
                                    label: AppConfig.importLabel,
                                    icon: AppConfig.importIcon,
                                    onPressed: _busy ? null : _import,
                                  ),
                                ],
                              )
                            : Row(
                                children: [
                                  Expanded(
                                    child: _Action(
                                      label: AppConfig.exportLabel,
                                      icon: AppConfig.exportIcon,
                                      primary: true,
                                      onPressed: _busy ? null : _export,
                                    ),
                                  ),
                                  const SizedBox(width: AppConfig.actionGap),
                                  Expanded(
                                    child: _Action(
                                      label: AppConfig.importLabel,
                                      icon: AppConfig.importIcon,
                                      onPressed: _busy ? null : _import,
                                    ),
                                  ),
                                ],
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
                  child: const _BackButton(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A [ScrollBehavior] that adds nothing: no scrollbar over the page.
class _NoScrollbar extends ScrollBehavior {
  const _NoScrollbar();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}

/// The floating "← Settings" pill: the page's title and its way out in one.
///
/// One pill, one highlight: the hover fill belongs to the glass surface rather
/// than to a plate inside it, so hovering lights the whole button instead of
/// drawing a second pill within the first.
class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return GlassSurface(
      radius: AppConfig.fabSize / 2,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => Navigator.of(context).maybePop(),
          customBorder: const StadiumBorder(),
          hoverColor: palette.hover,
          // Hover only: the press ripple is a flash the design does not draw.
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          child: SizedBox(
            height: AppConfig.fabSize,
            child: Padding(
              // The arrow sits a shade closer to the edge than the label does.
              padding: const EdgeInsets.only(left: 16, right: 20),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    AppConfig.backIcon,
                    size: AppConfig.fabIconSize,
                    color: palette.ink,
                  ),
                  const SizedBox(width: AppConfig.headGap),
                  Text(
                    AppConfig.settingsTitle,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A titled group: heading, hint, then its content.
class _Block extends StatelessWidget {
  const _Block({required this.title, required this.hint, required this.child});

  final String title;
  final String hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: theme.textTheme.titleMedium),
        const SizedBox(height: AppConfig.bubbleGap),
        Text(
          hint,
          style: theme.textTheme.bodyMedium?.copyWith(color: palette.muted),
        ),
        const SizedBox(height: AppConfig.emptyArtGap),
        child,
      ],
    );
  }
}

/// One theme: a miniature of its page and dots, its name, and a tick when it is
/// the one in force.
class _ThemeRow extends StatelessWidget {
  const _ThemeRow({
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
    final corners = BorderRadius.circular(AppConfig.settingsRowRadius);
    return Material(
      color: selected ? palette.accentSoft : palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: corners,
        side: BorderSide(
          color: selected ? palette.accent : palette.line,
          width: AppConfig.settingsRowBorderWidth,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: corners,
        hoverColor: palette.hover,
        child: Container(
          height: AppConfig.settingsRowHeight,
          padding: const EdgeInsets.only(
            left: AppConfig.settingsRowPadLeft,
            right: AppConfig.settingsRowPadRight,
          ),
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              _Swatch(preset: preset),
              const SizedBox(width: AppConfig.gutter),
              Expanded(
                child: Text(
                  preset.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
              if (selected)
                Icon(
                  AppConfig.selectedIcon,
                  size: AppConfig.selectedIconSize,
                  color: palette.accent,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A miniature of the preset: its page, its text tone and its accent.
class _Swatch extends StatelessWidget {
  const _Swatch({required this.preset});

  final ThemePreset preset;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppConfig.swatchWidth,
      height: AppConfig.swatchHeight,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: preset.page,
        borderRadius: BorderRadius.circular(AppConfig.swatchRadius),
        border: Border.all(
          color: const Color(0xFF808080).withValues(alpha: 0.35),
          width: AppConfig.hairline,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _dot(preset.text),
          const SizedBox(width: AppConfig.swatchDotGap),
          _dot(preset.accent),
        ],
      ),
    );
  }

  static Widget _dot(Color color) => Container(
    width: AppConfig.swatchDot,
    height: AppConfig.swatchDot,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// A backup action: filled for the primary one, a hairline outline for the
/// other.
class _Action extends StatelessWidget {
  const _Action({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.primary = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = Palette.of(context);

    final fill = primary ? palette.accent : palette.surface;
    final fillHover = primary ? palette.accentHover : palette.hover;
    final labelColor = primary ? palette.onAccent : palette.ink;
    final edge = primary ? palette.accent : palette.line;

    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(
        Size.fromHeight(AppConfig.buttonHeight),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AppConfig.gutter),
      ),
      textStyle: WidgetStatePropertyAll(
        theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
      iconSize: const WidgetStatePropertyAll(AppConfig.fabIconSize),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConfig.buttonRadius),
          side: BorderSide(
            color: edge,
            width: AppConfig.settingsRowBorderWidth,
          ),
        ),
      ),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return fill.withValues(alpha: primary ? 0.5 : 1);
        }
        return states.contains(WidgetState.hovered) ? fillHover : fill;
      }),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.disabled) ? palette.faint : labelColor,
      ),
    );

    return primary
        ? FilledButton.icon(
            onPressed: onPressed,
            style: style,
            icon: Icon(icon),
            label: Text(label),
          )
        : OutlinedButton.icon(
            onPressed: onPressed,
            style: style,
            icon: Icon(icon),
            label: Text(label),
          );
  }
}
