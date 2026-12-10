import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../domain/entities/entities.dart';
import '../theme/palette.dart';
import 'reply_list_entry.dart';

/// Draws a [ReplyList] as a single sheet: flat rows divided by inset hairlines
/// on the page tone, with the total as a tinted band along the bottom. One
/// container, not a bordered card per entry — a day with one entry used to be
/// three borders deep before any text appeared.
///
/// Nothing is truncated. A title wraps as far as it needs, the figure stays
/// pinned top-right on tabular digits so a long title never moves it, and the
/// badges wrap onto new lines on a narrow phone — so the list needs no sideways
/// scroller at any width.
class ReplyListView extends StatelessWidget {
  const ReplyListView({required this.list, super.key});

  final ReplyList list;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = Palette.of(context);
    final body = theme.textTheme.labelLarge;
    final footer = list.footer;

    // A hairline between rows, inset to the rows' padding so it reads as a
    // rule under the text above rather than another box edge.
    final divider = Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppConfig.listCardPadX),
      child: Container(height: AppConfig.hairline, color: palette.line),
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.paper,
        borderRadius: BorderRadius.circular(AppConfig.tileRadius),
        border: Border.all(color: palette.line, width: AppConfig.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, card) in list.cards.indexed) ...[
            if (index > 0) divider,
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConfig.listCardPadX,
                vertical: AppConfig.listCardPadY,
              ),
              child: ReplyListEntry(
                card: card,
                style: body?.copyWith(fontWeight: FontWeight.w500),
              ),
            ),
          ],
          if (footer != null)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConfig.listCardPadX,
                vertical: AppConfig.listCardPadY,
              ),
              decoration: BoxDecoration(
                color: palette.hover,
                border: Border(
                  top: BorderSide(
                    color: palette.line,
                    width: AppConfig.hairline,
                  ),
                ),
              ),
              child: ReplyListEntry(
                card: footer,
                style: body?.copyWith(fontWeight: FontWeight.w700),
                isFooter: true,
              ),
            ),
        ],
      ),
    );
  }
}
