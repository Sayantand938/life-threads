import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../domain/bots/bot_command.dart';
import '../theme/palette.dart';

/// One offered command: what to type on the left, what it does on the right.
class CommandPaletteRow extends StatelessWidget {
  const CommandPaletteRow({
    required this.command,
    required this.divided,
    required this.narrow,
    required this.onTap,
    super.key,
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
                vertical: narrow ? AppConfig.menuRowPadYNarrow : 0,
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
