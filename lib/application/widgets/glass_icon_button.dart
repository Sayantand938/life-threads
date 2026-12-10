import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../theme/palette.dart';
import 'glass_surface.dart';

/// A round glass button over the conversation: the menu, the settings gear.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return GlassSurface(
      radius: AppConfig.fabSize / 2,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            hoverColor: palette.hover,
            // Hover only: the press ripple is a flash the design does not draw.
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            child: SizedBox.square(
              dimension: AppConfig.fabSize,
              child: Icon(
                icon,
                size: AppConfig.fabIconSize,
                color: palette.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
