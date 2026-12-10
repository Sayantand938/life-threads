import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../theme/app_icons.dart';
import '../theme/palette.dart';
import 'theme_swatch.dart';

/// One theme: a miniature of its page and dots, its name, and a tick when it is
/// the one in force.
class ThemeRow extends StatelessWidget {
  const ThemeRow({
    required this.preset,
    required this.selected,
    required this.onTap,
    super.key,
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
              ThemeSwatch(preset: preset),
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
                  AppIcons.selected,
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
