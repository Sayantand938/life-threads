import 'package:material_ui/material_ui.dart';

import '../../domain/bots/bot_engine.dart';
import '../../core/config/app_config.dart';
import '../theme/palette.dart';
import 'composer_column.dart';
import '../breakpoints.dart';
import 'command_palette_row.dart';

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
    final narrow = context.isNarrow;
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
                  CommandPaletteRow(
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
