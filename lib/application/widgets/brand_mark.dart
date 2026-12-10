import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../theme/app_icons.dart';
import '../theme/palette.dart';

/// The app's mark and name, as drawn at the top of the sidebar.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: AppConfig.brandMarkSize,
          height: AppConfig.brandMarkSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: palette.accent,
            borderRadius: BorderRadius.circular(AppConfig.brandMarkRadius),
          ),
          child: Icon(
            AppIcons.brand,
            size: AppConfig.brandMarkIconSize,
            color: palette.onAccent,
          ),
        ),
        const SizedBox(width: AppConfig.headGap),
        Text(AppConfig.appName, style: Theme.of(context).textTheme.titleLarge),
      ],
    );
  }
}
