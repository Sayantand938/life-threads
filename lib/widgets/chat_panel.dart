import 'package:material_ui/material_ui.dart';

import '../bots/bot_engine.dart';
import '../config/app_config.dart';
import '../models/models.dart';
import '../theme/palette.dart';
import 'bot_avatar.dart';
import 'command_palette.dart';
import 'composer_column.dart';
import 'empty_thread_state.dart';
import 'glass_surface.dart';
import 'message_bubble.dart';
import 'message_composer.dart';

class ChatPanel extends StatefulWidget {
  const ChatPanel({
    required this.thread,
    required this.controller,
    required this.composerFocus,
    required this.onSend,
    required this.onPickCommand,
    required this.onOpenSettings,
    this.onOpenMenu,
    super.key,
  });

  final ChatThread thread;
  final TextEditingController controller;
  final FocusNode composerFocus;
  final VoidCallback onSend;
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
    final narrow =
        MediaQuery.sizeOf(context).width < AppConfig.sidebarBreakpoint;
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
          child: const _Fade(solidAtBottom: false),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: ValueListenableBuilder<double>(
            valueListenable: _composerHeight,
            builder: (context, composerHeight, _) => SizedBox(
              height: composerHeight + AppConfig.edgeFade,
              child: const _Fade(solidAtBottom: true),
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
                _GlassButton(
                  icon: AppConfig.menuIcon,
                  tooltip: AppConfig.botsLabel,
                  onPressed: openMenu,
                ),
                const SizedBox(width: AppConfig.headGap),
              ],
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _ThreadHead(bot: thread.bot),
                ),
              ),
              const SizedBox(width: AppConfig.headGap),
              _GlassButton(
                icon: AppConfig.settingsIcon,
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
              MessageComposer(
                key: _composerKey,
                controller: controller,
                focusNode: widget.composerFocus,
                onSend: widget.onSend,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The canvas tone fading out, painted behind the floating chrome so a message
/// does not bleed across a pill's edge. Never takes a pointer.
class _Fade extends StatelessWidget {
  const _Fade({required this.solidAtBottom});

  /// Which edge is solid: the composer fades upward, the header downward.
  final bool solidAtBottom;

  @override
  Widget build(BuildContext context) {
    final page = Palette.of(context).paper;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: solidAtBottom ? Alignment.bottomCenter : Alignment.topCenter,
            end: solidAtBottom ? Alignment.topCenter : Alignment.bottomCenter,
            // Solid under the chrome, then gone: the hue stays the canvas tone
            // as it thins, unlike a fade to transparent black.
            colors: [page, page, page.withValues(alpha: 0)],
            stops: const [0, 0.45, 1],
          ),
        ),
      ),
    );
  }
}

/// A round glass button over the conversation: the menu, the settings gear.
class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return GlassSurface(
      radius: AppConfig.fabSize / 2,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            hoverColor: palette.hover,
            // Hover only: the press ripple is a flash the design does not draw.
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            child: SizedBox.square(
              dimension: AppConfig.fabSize,
              child: Icon(
                icon,
                size: AppConfig.fabIconSize,
                color: palette.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Avatar, name and tagline in one floating pill.
class _ThreadHead extends StatelessWidget {
  const _ThreadHead({required this.bot});

  final Bot bot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = Palette.of(context);
    return GlassSurface(
      radius: AppConfig.fabSize,
      padding: const EdgeInsets.only(
        left: AppConfig.headPadLeft,
        right: AppConfig.headPadRight,
        top: AppConfig.headPadY,
        bottom: AppConfig.headPadY,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          BotAvatar(bot: bot, size: AppConfig.headerAvatarSize),
          const SizedBox(width: AppConfig.headGap),
          // The pill gives up its width first: a long name ends in an ellipsis
          // rather than under the settings button.
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  bot.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge,
                ),
                Text(
                  bot.tagline,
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
    );
  }
}
