import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../domain/entities/entities.dart';
import '../theme/palette.dart';
import 'bot_avatar.dart';
import 'glass_surface.dart';

/// Avatar, name and tagline in one floating pill.
class ThreadHead extends StatelessWidget {
  const ThreadHead({required this.bot, super.key});

  final Bot bot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = Palette.of(context);
    return GlassSurface(
      radius: AppConfig.fabSize,
      padding: const EdgeInsets.only(
        left: AppConfig.headPadLeft,
        right: AppConfig.headPadRight,
        top: AppConfig.headPadY,
        bottom: AppConfig.headPadY,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          BotAvatar(bot: bot, size: AppConfig.headerAvatarSize),
          const SizedBox(width: AppConfig.headGap),
          // The pill gives up its width first: a long name ends in an ellipsis
          // rather than under the settings button.
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  bot.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge,
                ),
                Text(
                  bot.tagline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: palette.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
