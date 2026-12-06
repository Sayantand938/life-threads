import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../theme/palette.dart';

class MessageComposer extends StatelessWidget {
  const MessageComposer({
    required this.controller,
    required this.focusNode,
    required this.onSend,
    super.key,
  });

  final TextEditingController controller;

  /// Held by the screen so `/` can put the caret here from anywhere.
  final FocusNode focusNode;

  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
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
          color: palette.composerSurface,
          borderRadius: BorderRadius.circular(AppConfig.composerRadius),
          border: Border.all(
            color: palette.border,
            width: AppConfig.composerBorderWidth,
          ),
        ),
        child: Row(
          // Centred so the send button sits on the middle of the single line of
          // text rather than on the bottom of its box.
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                minLines: 1,
                maxLines: AppConfig.composerMaxLines,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                style: Theme.of(context).textTheme.bodyLarge,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: AppConfig.composerHint,
                  hintStyle: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: palette.hint),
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
                backgroundColor: palette.accent,
                foregroundColor: palette.onAccent,
                minimumSize: const Size.square(AppConfig.sendButtonSize),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
