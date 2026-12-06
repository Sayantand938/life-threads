import 'package:material_ui/material_ui.dart';

import '../bots/bot_engine.dart';
import '../config/app_config.dart';
import '../theme/palette.dart';
import 'composer_column.dart';

/// The commands a bot offers while a single `/word` is still being typed.
/// Picking one completes the command instead of sending it.
///
/// A floating menu above the composer, two even columns per row as the design
/// draws it: the command on the left, what it does on the right.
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
    final palette = Palette.of(context);
    final narrow =
        MediaQuery.sizeOf(context).width < AppConfig.sidebarBreakpoint;
    final corners = BorderRadius.circular(AppConfig.menuRadius);

    return ComposerColumn(
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: corners,
          border: Border.all(
            color: palette.line,
            width: AppConfig.menuBorderWidth,
          ),
          boxShadow: palette.overlayShadow,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: AppConfig.menuMaxHeight),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (index, command) in commands.indexed)
                  _Row(
                    command: command,
                    divided: index > 0,
                    narrow: narrow,
                    onTap: () => onPick(command),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.command,
    required this.divided,
    required this.narrow,
    required this.onTap,
  });

  final BotCommand command;
  final bool divided;
  final bool narrow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = Palette.of(context);
    final usage = Text(
      command.usage,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
    );
    final help = Text(
      command.help,
      maxLines: narrow ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodyMedium?.copyWith(color: palette.muted),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        border: divided
            ? Border(
                top: BorderSide(color: palette.line, width: AppConfig.hairline),
              )
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          hoverColor: palette.hover,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppConfig.menuRowHeight,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppConfig.menuRowPadX,
                vertical: narrow ? 8 : 0,
              ),
              child: narrow
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [usage, help],
                    )
                  : Row(
                      children: [
                        Expanded(child: usage),
                        const SizedBox(width: AppConfig.menuColumnGap),
                        Expanded(child: help),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
