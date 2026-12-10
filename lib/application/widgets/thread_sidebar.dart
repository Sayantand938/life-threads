import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../domain/entities/entities.dart';
import '../theme/palette.dart';
import 'brand_mark.dart';
import 'bot_row.dart';

/// The bots, as the design's sidebar: the app's mark, a small section label and
/// one row per bot. A wide window docks it beside the conversation; a narrow one
/// slides it over the top as a drawer, drawn exactly the same way.
class ThreadSidebar extends StatelessWidget {
  const ThreadSidebar({
    required this.threads,
    required this.activeThread,
    required this.onSelect,
    super.key,
  });

  final List<ChatThread> threads;
  final ChatThread activeThread;
  final ValueChanged<ChatThread> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    // 12px of sidebar padding plus the row's own 8px, as the design lines up
    // the mark with the bot rows below it.
    const inset = AppConfig.sidebarPadding + AppConfig.brandPadX;

    return Container(
      decoration: BoxDecoration(
        color: palette.sidebarSurface,
        border: Border(
          right: BorderSide(color: palette.line, width: AppConfig.hairline),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              inset,
              AppConfig.gutter + AppConfig.brandTop,
              inset,
              AppConfig.brandBottom,
            ),
            child: const BrandMark(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              inset,
              0,
              inset,
              AppConfig.brandPadX,
            ),
            child: Text(
              AppConfig.botsLabel,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontSize: AppConfig.sidebarLabelFontSize,
                fontWeight: FontWeight.w500,
                color: palette.faint,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppConfig.sidebarPadding,
                0,
                AppConfig.sidebarPadding,
                AppConfig.sidebarPadding,
              ),
              children: [
                for (final thread in threads)
                  BotRow(
                    thread: thread,
                    active: identical(thread, activeThread),
                    onTap: () => onSelect(thread),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
