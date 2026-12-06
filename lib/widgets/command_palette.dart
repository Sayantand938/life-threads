import 'package:material_ui/material_ui.dart';

import '../bots/bot_engine.dart';
import '../config/app_config.dart';
import '../theme/palette.dart';

/// The commands a bot offers while a single `/word` is still being typed.
/// Picking one completes the command instead of sending it.
class CommandPalette extends StatelessWidget {
  const CommandPalette({
    required this.commands,
    required this.onPick,
    super.key,
  });

  final List<BotCommand> commands;
  final ValueChanged<BotCommand> onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = Palette.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppConfig.gutter,
        0,
        AppConfig.gutter,
        AppConfig.bubbleGap * 2,
      ),
      decoration: BoxDecoration(
        color: palette.composerSurface,
        borderRadius: BorderRadius.circular(AppConfig.tileRadius),
        border: Border.all(color: palette.border, width: AppConfig.hairline),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxHeight: AppConfig.paletteMaxHeight,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (index, command) in commands.indexed) ...[
                if (index > 0)
                  Divider(
                    height: AppConfig.hairline,
                    thickness: AppConfig.hairline,
                    color: palette.divider,
                  ),
                InkWell(
                  onTap: () => onPick(command),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: AppConfig.paletteRowPadding,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            command.usage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        const SizedBox(width: AppConfig.inlineGap),
                        Flexible(
                          child: Text(
                            command.help,
                            maxLines: 1,
                            textAlign: TextAlign.right,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: palette.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
