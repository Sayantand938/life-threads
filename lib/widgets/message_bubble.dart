import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../models/models.dart';
import '../theme/palette.dart';
import 'reply_list_view.dart';

/// One message. Mine is a tailed bubble on the right; a bot's is a card on the
/// left, with its icon in a chip and — when it carries one — a real table.
class MessageBubble extends StatelessWidget {
  const MessageBubble({required this.message, super.key});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final mine = message.fromMe;
    final palette = Palette.of(context);
    final window = MediaQuery.sizeOf(context).width;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: AppConfig.bubbleGap),
        padding: const EdgeInsets.symmetric(
          horizontal: AppConfig.cardPadding,
          vertical: AppConfig.bubblePadding,
        ),
        constraints: BoxConstraints(
          maxWidth:
              window *
              (window < AppConfig.sidebarBreakpoint
                  ? AppConfig.bubbleMaxWidthFactorNarrow
                  : AppConfig.bubbleMaxWidthFactor),
        ),
        decoration: mine ? _mine(palette) : _card(palette),
        child: mine
            ? Text(
                message.text,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: palette.onOutgoing),
              )
            : _Reply(message: message),
      ),
    );
  }

  BoxDecoration _mine(Palette palette) => BoxDecoration(
    color: palette.outgoingBubble,
    borderRadius: BorderRadius.only(
      topLeft: AppConfig.bubbleRadius,
      topRight: AppConfig.bubbleRadius,
      bottomLeft: AppConfig.bubbleRadius,
      bottomRight: AppConfig.bubbleTailRadius,
    ),
  );

  BoxDecoration _card(Palette palette) => BoxDecoration(
    color: palette.cardSurface,
    borderRadius: BorderRadius.circular(AppConfig.cardRadius),
    border: Border.all(color: palette.border, width: AppConfig.hairline),
  );
}

/// The bot side of a card: icon chip, text, and the list when there is one.
class _Reply extends StatelessWidget {
  const _Reply({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final list = message.list;
    final palette = Palette.of(context);
    final text = Text(
      message.text,
      style: Theme.of(context).textTheme.bodyLarge,
    );
    final icon = message.icon;
    if (icon == null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          text,
          if (list != null)
            Padding(
              padding: const EdgeInsets.only(top: AppConfig.cardGap),
              child: ReplyListView(list: list),
            ),
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      // Centred, so a one-line reply and a taller list reply both keep their
      // icon on the card's middle line instead of hanging from the top.
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: AppConfig.iconChipSize,
          height: AppConfig.iconChipSize,
          margin: const EdgeInsets.only(right: AppConfig.cardGap),
          decoration: BoxDecoration(
            color: palette.accentSoft,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: AppConfig.replyIconSize,
            color: palette.accent,
          ),
        ),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              text,
              if (list != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppConfig.cardGap),
                  child: ReplyListView(list: list),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
