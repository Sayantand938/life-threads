import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../theme/palette.dart';

/// A miniature of the preset: its page, its text tone and its accent.
class ThemeSwatch extends StatelessWidget {
  const ThemeSwatch({required this.preset, super.key});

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
