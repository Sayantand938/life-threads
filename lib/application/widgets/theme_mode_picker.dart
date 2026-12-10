import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../theme/app_icons.dart';
import '../theme/palette.dart';

/// The appearance mode: System, Light or Dark, as three segments in one
/// bordered plate. The selected segment sits on the accent wash with its icon
/// and label in the accent; the others stay quiet in the muted tone.
class ThemeModePicker extends StatelessWidget {
  const ThemeModePicker({
    required this.mode,
    required this.onChanged,
    super.key,
  });

  final ThemeMode mode;
  final ValueChanged<ThemeMode> onChanged;

  static const _options = [
    (ThemeMode.system, AppIcons.modeSystem, AppConfig.modeSystem),
    (ThemeMode.light, AppIcons.modeLight, AppConfig.modeLight),
    (ThemeMode.dark, AppIcons.modeDark, AppConfig.modeDark),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final corners = BorderRadius.circular(AppConfig.settingsRowRadius);
    return Material(
      color: palette.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: corners,
        side: BorderSide(
          color: palette.line,
          width: AppConfig.settingsRowBorderWidth,
        ),
      ),
      child: SizedBox(
        height: AppConfig.themeModeHeight,
        child: Row(
          children: [
            for (final (value, icon, label) in _options)
              Expanded(
                child: InkWell(
                  onTap: () => onChanged(value),
                  hoverColor: palette.hover,
                  child: Container(
                    color: value == mode ? palette.accentSoft : null,
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          icon,
                          size: AppConfig.selectedIconSize,
                          color: value == mode ? palette.accent : palette.muted,
                        ),
                        const SizedBox(width: AppConfig.listBadgePadX),
                        Text(
                          label,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: value == mode
                                    ? palette.accent
                                    : palette.muted,
                                fontWeight: value == mode
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
