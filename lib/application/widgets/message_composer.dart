import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../theme/palette.dart';
import 'composer_column.dart';
import 'glass_surface.dart';
import '../breakpoints.dart';
import '../theme/app_icons.dart';

class MessageComposer extends StatelessWidget {
  const MessageComposer({
    required this.controller,
    required this.focusNode,
    required this.onSend,
    this.enabled = true,
    this.hintText = AppConfig.composerHint,
    super.key,
  });

  final TextEditingController controller;

  /// Held by the screen so `/` can put the caret here from anywhere.
  final FocusNode focusNode;

  final VoidCallback onSend;

  /// Held while an AI call is in flight, so nothing queues up behind a
  /// model that has not answered yet.
  final bool enabled;

  final String hintText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = Palette.of(context);
    final narrow = context.isNarrow;
    final textSize = narrow
        ? AppConfig.composerTextSizeNarrow
        : AppConfig.composerTextSize;

    return Padding(
      padding: EdgeInsets.only(
        // The SafeArea above already leaves the home-bar inset, so this is only
        // the air between the box and the edge of the window.
        bottom: narrow ? AppConfig.narrowInset : AppConfig.composerBottom,
      ),
      child: ComposerColumn(
        // Glass, like the header and the settings button it floats beside.
        // The hairline lightens while the field has focus.
        child: ListenableBuilder(
          listenable: focusNode,
          builder: (context, _) => GlassSurface(
            radius: AppConfig.composerRadius,
            borderColor: focusNode.hasFocus ? palette.faint : null,
            padding: const EdgeInsets.only(
              left: AppConfig.composerPadX,
              right: AppConfig.composerPadY,
              top: AppConfig.composerPadY,
              bottom: AppConfig.composerPadY,
            ),
            child: Row(
              // Centred so the send button sits on the middle of the single
              // line of text rather than on the bottom of its box.
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    minLines: 1,
                    maxLines: AppConfig.composerMaxLines,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) {
                      if (enabled) onSend();
                    },
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: textSize,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: AppConfig.composerFieldPadY,
                      ),
                      hintText: hintText,
                      hintStyle: theme.textTheme.bodyLarge?.copyWith(
                        fontSize: textSize,
                        color: palette.faint,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppConfig.composerSendGap),
                IconButton(
                  onPressed: enabled ? onSend : null,
                  tooltip: AppConfig.sendTooltip,
                  icon: const Icon(AppIcons.send, size: AppConfig.sendIconSize),
                  style: IconButton.styleFrom(
                    backgroundColor: palette.accent,
                    foregroundColor: palette.onAccent,
                    fixedSize: const Size.square(AppConfig.sendButtonSize),
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppConfig.sendButtonRadius,
                      ),
                    ),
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
