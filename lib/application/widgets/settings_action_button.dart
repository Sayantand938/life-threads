import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../theme/palette.dart';

/// A backup action: filled for the primary one, a hairline outline for the
/// other.
class SettingsActionButton extends StatelessWidget {
  const SettingsActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.primary = false,
    super.key,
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
