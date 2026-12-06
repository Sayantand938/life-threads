import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../models/models.dart';
import 'bot_avatar.dart';
import 'empty_thread_state.dart';
import 'message_bubble.dart';
import 'message_composer.dart';

class ChatPanel extends StatelessWidget {
  const ChatPanel({
    required this.thread,
    required this.controller,
    required this.onSend,
    super.key,
  });

  final ChatThread thread;
  final TextEditingController controller;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final messages = thread.messages;
    return Column(
      children: [
        _BotHeader(bot: thread.bot),
        Expanded(
          child: messages.isEmpty
              ? EmptyThreadState(bot: thread.bot)
              // Reverse order keeps the newest message pinned to the bottom.
              : ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConfig.gutter,
                    vertical: AppConfig.bubbleGap * 2,
                  ),
                  itemCount: messages.length,
                  itemBuilder: (context, i) =>
                      MessageBubble(message: messages[messages.length - 1 - i]),
                ),
        ),
        MessageComposer(controller: controller, onSend: onSend),
      ],
    );
  }
}

class _BotHeader extends StatelessWidget {
  const _BotHeader({required this.bot});

  final Bot bot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConfig.gutter,
        vertical: AppConfig.bubbleGap * 2,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: AppConfig.ink.withValues(alpha: 0.08),
            width: AppConfig.hairline,
          ),
        ),
      ),
      child: Row(
        children: [
          BotAvatar(bot: bot, size: AppConfig.headerAvatarSize),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(bot.name, style: theme.textTheme.bodyLarge),
                Text(bot.tagline, style: theme.textTheme.labelLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
