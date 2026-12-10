import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../domain/conversation/chat_thread.dart';
import '../theme/palette.dart';
import 'bot_avatar.dart';

/// One row: avatar, name and the bot's tagline.
class BotRow extends StatelessWidget {
  const BotRow({
    required this.thread,
    required this.active,
    required this.onTap,
    super.key,
  });

  final ChatThread thread;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = Palette.of(context);
    final corners = BorderRadius.circular(AppConfig.tileRadius);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppConfig.botRowGap),
      child: Material(
        color: active ? palette.active : Colors.transparent,
        borderRadius: corners,
        child: InkWell(
          onTap: onTap,
          borderRadius: corners,
          hoverColor: palette.hover,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConfig.botRowPadX,
              vertical: AppConfig.botRowPadY,
            ),
            child: Row(
              children: [
                BotAvatar(bot: thread.bot, size: AppConfig.botAvatarSize),
                const SizedBox(width: AppConfig.inlineGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        thread.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: active
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                      Text(
                        thread.bot.tagline,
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
          ),
        ),
      ),
    );
  }
}
