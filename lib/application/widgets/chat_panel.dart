import 'package:material_ui/material_ui.dart';

import '../../domain/bots/bot_engine.dart';
import '../../core/config/app_config.dart';
import '../../domain/entities/entities.dart';
import 'command_palette.dart';
import 'composer_column.dart';
import 'empty_thread_state.dart';
import 'message_bubble.dart';
import 'message_composer.dart';
import '../breakpoints.dart';
import '../theme/app_icons.dart';
import 'backdrop_fade.dart';
import 'glass_icon_button.dart';
import 'thread_head.dart';

class ChatPanel extends StatefulWidget {
  const ChatPanel({
    required this.thread,
    required this.controller,
    required this.composerFocus,
    required this.onSend,
    required this.onPickCommand,
    required this.onOpenSettings,
    this.onOpenMenu,
    this.aiBusy = false,
    super.key,
  });

  final ChatThread thread;
  final TextEditingController controller;
  final FocusNode composerFocus;
  final VoidCallback onSend;

  /// An AI call is in flight for this conversation: show that it is
  /// thinking over the composer, and hold the send button.
  final bool aiBusy;
  final ValueChanged<BotCommand> onPickCommand;
  final VoidCallback onOpenSettings;

  /// Opens the bot list when the window is too narrow to dock it. Null on a wide
  /// window, where the list is always in view and no menu button is drawn.
  final VoidCallback? onOpenMenu;

  @override
  State<ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends State<ChatPanel> {
  final _composerKey = GlobalKey();

  /// How much room the floating composer takes, so the newest message stops
  /// above it however many lines the field grows to.
  final _composerHeight = ValueNotifier<double>(
    AppConfig.composerDefaultHeight,
  );

  @override
  void dispose() {
    _composerHeight.dispose();
    super.dispose();
  }

  /// The field wraps and grows while typing, so its height is measured after the
  /// frame rather than guessed.
  void _syncComposerHeight() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final box = _composerKey.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      if ((box.size.height - _composerHeight.value).abs() < 0.5) return;
      _composerHeight.value = box.size.height;
    });
  }

  @override
  Widget build(BuildContext context) {
    final thread = widget.thread;
    final controller = widget.controller;
    final narrow = context.isNarrow;
    final top = narrow ? AppConfig.narrowInset : AppConfig.floatingInset;
    final side = narrow ? AppConfig.narrowInset : AppConfig.pageInset;
    final messages = thread.messages;
    _syncComposerHeight();

    return Stack(
      children: [
        Positioned.fill(
          child: ValueListenableBuilder<double>(
            valueListenable: _composerHeight,
            builder: (context, composerHeight, _) => messages.isEmpty
                ? EmptyThreadState(bot: thread.bot)
                // Reverse order keeps the newest message pinned to the bottom.
                // The scroll view keeps the pane's full width so its scrollbar
                // sits on the edge; each message is drawn in the composer's
                // column, so the two line up edge for edge.
                : ListView.builder(
                    reverse: true,
                    padding: EdgeInsets.only(
                      top: AppConfig.threadPaddingTop,
                      bottom: composerHeight + AppConfig.threadPaddingBottom,
                    ),
                    itemCount: messages.length,
                    itemBuilder: (context, i) => ComposerColumn(
                      child: MessageBubble(
                        message: messages[messages.length - 1 - i],
                      ),
                    ),
                  ),
          ),
        ),
        // Backdrop fades: the canvas tone under the floating chrome, gone by the
        // far edge, so a message scrolls in and out of the pills softly instead
        // of running into them. They take no taps.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: top + AppConfig.fabSize + AppConfig.edgeFade,
          child: const BackdropFade(solidAtBottom: false),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: ValueListenableBuilder<double>(
            valueListenable: _composerHeight,
            builder: (context, composerHeight, _) => SizedBox(
              height: composerHeight + AppConfig.edgeFade,
              child: const BackdropFade(solidAtBottom: true),
            ),
          ),
        ),
        // One row of chrome across the top: the menu on a narrow window, then
        // the thread's pill, then the settings button pinned right. The pill
        // gives up width before the row can overflow, so the two never overlap.
        Positioned(
          top: top,
          left: side,
          right: side,
          child: Row(
            children: [
              if (widget.onOpenMenu case final openMenu?) ...[
                GlassIconButton(
                  icon: AppIcons.menu,
                  tooltip: AppConfig.botsLabel,
                  onPressed: openMenu,
                ),
                const SizedBox(width: AppConfig.headGap),
              ],
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ThreadHead(bot: thread.bot),
                ),
              ),
              const SizedBox(width: AppConfig.headGap),
              GlassIconButton(
                icon: AppIcons.settings,
                tooltip: AppConfig.settingsTooltip,
                onPressed: widget.onOpenSettings,
              ),
            ],
          ),
        ),
        // The suggestions sit on the composer and the composer on the
        // conversation, so both float over the messages that scroll under them.
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Only the menu is rebuilt as the field changes.
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, _) {
                  final suggestions =
                      thread.engine?.suggest(value.text) ??
                      const <BotCommand>[];
                  if (suggestions.isEmpty) return const SizedBox.shrink();
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CommandPalette(
                        commands: suggestions,
                        onPick: widget.onPickCommand,
                      ),
                      const SizedBox(height: AppConfig.menuGap),
                    ],
                  );
                },
              ),
              if (widget.aiBusy)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppConfig.menuGap),
                  child: ComposerColumn(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: AppConfig.replyIconSize,
                            height: AppConfig.replyIconSize,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: AppConfig.inlineGap),
                          Text(AppConfig.aiThinkingLabel),
                        ],
                      ),
                    ),
                  ),
                ),
              MessageComposer(
                key: _composerKey,
                controller: controller,
                focusNode: widget.composerFocus,
                enabled: !widget.aiBusy,
                hintText: thread.bot.kind == BotKind.aiAgent
                    ? AppConfig.aiComposerHint
                    : AppConfig.composerHint,
                onSend: widget.onSend,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
