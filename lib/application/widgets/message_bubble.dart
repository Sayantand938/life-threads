import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../domain/entities/entities.dart';
import '../theme/palette.dart';
import '../breakpoints.dart';
import 'reply_message.dart';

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
              (context.isNarrow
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
            : ReplyMessage(message: message),
      ),
    );
  }

  BoxDecoration _mine(Palette palette) => BoxDecoration(
    color: palette.outgoingBubble,
    borderRadius: BorderRadius.only(
      topLeft: Radius.circular(AppConfig.bubbleRadius),
      topRight: Radius.circular(AppConfig.bubbleRadius),
      bottomLeft: Radius.circular(AppConfig.bubbleRadius),
      bottomRight: Radius.circular(AppConfig.bubbleTailRadius),
    ),
  );

  BoxDecoration _card(Palette palette) => BoxDecoration(
    color: palette.surface,
    borderRadius: BorderRadius.circular(AppConfig.cardRadius),
    border: Border.all(color: palette.line, width: AppConfig.hairline),
  );
}
