import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../models/models.dart';
import '../theme/palette.dart';
import 'bot_avatar.dart';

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
    // Material ancestor so ListTile ink and selection colours paint here.
    return Material(
      color: Palette.of(context).sidebarSurface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppConfig.gutter,
              AppConfig.gutter,
              AppConfig.gutter,
              AppConfig.bubbleGap,
            ),
            child: Text(
              AppConfig.botsLabel,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: threads.length,
              itemBuilder: (context, i) => _ThreadTile(
                thread: threads[i],
                active: identical(threads[i], activeThread),
                onTap: () => onSelect(threads[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThreadTile extends StatelessWidget {
  const _ThreadTile({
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
    return Padding(
      padding: const EdgeInsets.only(bottom: AppConfig.tightGap),
      child: ListTile(
        dense: true,
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConfig.tileRadius),
        ),
        selected: active,
        selectedTileColor: palette.accentWash,
        leading: BotAvatar(bot: thread.bot, size: AppConfig.botAvatarSize),
        title: Text(
          thread.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        subtitle: Text(
          thread.bot.tagline,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelLarge?.copyWith(fontSize: 11),
        ),
      ),
    );
  }
}
