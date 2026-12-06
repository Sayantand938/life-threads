import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../models/models.dart';
import '../theme/palette.dart';

class EmptyThreadState extends StatelessWidget {
  const EmptyThreadState({required this.bot, super.key});

  final Bot bot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = Palette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConfig.composerGutter),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: AppConfig.emptyArtSize,
              height: AppConfig.emptyArtSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.sidebarSurface,
                borderRadius: BorderRadius.circular(AppConfig.emptyArtRadius),
                border: Border.all(
                  color: palette.line,
                  width: AppConfig.hairline,
                ),
                boxShadow: palette.shadow,
              ),
              child: Icon(
                AppConfig.emptyIcon(bot.kind),
                size: AppConfig.emptyIconSize,
                color: palette.muted,
              ),
            ),
            const SizedBox(height: AppConfig.emptyArtGap),
            Text(AppConfig.emptyTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppConfig.tightGap),
            Text(
              AppConfig.emptyHint(bot),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(color: palette.muted),
            ),
          ],
        ),
      ),
    );
  }
}
