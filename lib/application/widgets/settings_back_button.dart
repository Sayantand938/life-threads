import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../theme/app_icons.dart';
import '../theme/palette.dart';
import 'glass_surface.dart';

/// The floating "← Settings" pill: the page's title and its way out in one.
///
/// One pill, one highlight: the hover fill belongs to the glass surface rather
/// than to a plate inside it, so hovering lights the whole button instead of
/// drawing a second pill within the first.
class SettingsBackButton extends StatelessWidget {
  const SettingsBackButton({super.key});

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
              padding: const EdgeInsets.only(
                left: AppConfig.backButtonPadLeft,
                right: AppConfig.backButtonPadRight,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    AppIcons.back,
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
