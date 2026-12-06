import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';

class MessageComposer extends StatelessWidget {
  const MessageComposer({
    required this.controller,
    required this.onSend,
    super.key,
  });

  final TextEditingController controller;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppConfig.gutter,
        AppConfig.bubbleGap * 2,
        AppConfig.gutter,
        AppConfig.gutter,
      ),
      child: Container(
        padding: const EdgeInsets.only(left: 18, right: 6, top: 4, bottom: 4),
        decoration: BoxDecoration(
          color: AppConfig.composerSurface,
          borderRadius: BorderRadius.circular(AppConfig.composerRadius),
          border: Border.all(
            color: AppConfig.ink.withValues(alpha: 0.12),
            width: AppConfig.composerBorderWidth,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: AppConfig.composerMaxLines,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                style: Theme.of(context).textTheme.bodyLarge,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: AppConfig.composerHint,
                  hintStyle: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: AppConfig.ink.withValues(alpha: 0.4)),
                ),
              ),
            ),
            IconButton(
              onPressed: onSend,
              tooltip: AppConfig.sendTooltip,
              icon: const Icon(
                AppConfig.sendIcon,
                size: AppConfig.sendIconSize,
              ),
              style: IconButton.styleFrom(
                backgroundColor: AppConfig.accent,
                foregroundColor: Colors.white,
                minimumSize: const Size.square(AppConfig.sendButtonSize),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
