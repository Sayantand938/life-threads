import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../models/models.dart';
import '../theme/palette.dart';
import 'bot_avatar.dart';

/// The bots, as the design's sidebar: the app's mark, a small section label and
/// one row per bot. A wide window docks it beside the conversation; a narrow one
/// slides it over the top as a drawer, drawn exactly the same way.
class ThreadSidebar extends StatelessWidget {
  const ThreadSidebar({
    required this.threads,
    required this.activeThread,
    required this.onSelect,
    super.key,
  });

  final List<ChatThread> threads;
  final ChatThread activeThread;
  final ValueChanged<ChatThread> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    // 12px of sidebar padding plus the row's own 8px, as the design lines up
    // the mark with the bot rows below it.
    const inset = AppConfig.sidebarPadding + AppConfig.brandPadX;

    return Container(
      decoration: BoxDecoration(
        color: palette.sidebarSurface,
        border: Border(
          right: BorderSide(color: palette.line, width: AppConfig.hairline),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              inset,
              AppConfig.gutter + AppConfig.brandTop,
              inset,
              AppConfig.brandBottom,
            ),
            child: const _Brand(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              inset,
              0,
              inset,
              AppConfig.brandPadX,
            ),
            child: Text(
              AppConfig.botsLabel,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: palette.faint,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppConfig.sidebarPadding,
                0,
                AppConfig.sidebarPadding,
                AppConfig.sidebarPadding,
              ),
              children: [
                for (final thread in threads)
                  _BotRow(
                    thread: thread,
                    active: identical(thread, activeThread),
                    onTap: () => onSelect(thread),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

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
            AppConfig.brandIcon,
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

/// One row: avatar, name and the bot's tagline.
class _BotRow extends StatelessWidget {
  const _BotRow({
    required this.thread,
    required this.active,
    required this.onTap,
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
