import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../models/models.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({required this.message, super.key});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final mine = message.fromMe;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: AppConfig.bubbleGap),
        padding: const EdgeInsets.symmetric(
          horizontal: AppConfig.gutter,
          vertical: 11,
        ),
        constraints: BoxConstraints(
          maxWidth:
              MediaQuery.sizeOf(context).width * AppConfig.bubbleMaxWidthFactor,
        ),
        decoration: BoxDecoration(
          color: mine ? AppConfig.outgoingBubble : AppConfig.incomingBubble,
          borderRadius: BorderRadius.only(
            topLeft: AppConfig.bubbleRadius,
            topRight: AppConfig.bubbleRadius,
            bottomLeft: mine
                ? AppConfig.bubbleRadius
                : AppConfig.bubbleTailRadius,
            bottomRight: mine
                ? AppConfig.bubbleTailRadius
                : AppConfig.bubbleRadius,
          ),
        ),
        child: Text(
          message.text,
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: mine ? AppConfig.paper : AppConfig.ink),
        ),
      ),
    );
  }
}
