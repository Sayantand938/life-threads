import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../models/models.dart';
import '../theme/palette.dart';

/// Draws a [ReplyList]: the day's plate — one step deeper than the cards on it,
/// with a hairline border — holding one stacked card per entry and the day's
/// total under a rule.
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
    final border = Border.all(color: palette.line, width: AppConfig.hairline);

    return Container(
      padding: const EdgeInsets.all(AppConfig.listPadding),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.paper,
        borderRadius: BorderRadius.circular(AppConfig.tileRadius),
        border: border,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, card) in list.cards.indexed) ...[
            if (index > 0) const SizedBox(height: AppConfig.listCardGap),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConfig.listCardPadX,
                vertical: AppConfig.listCardPadY,
              ),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(AppConfig.tileRadius),
                border: border,
              ),
              child: _Entry(
                card: card,
                style: body?.copyWith(fontWeight: FontWeight.w500),
              ),
            ),
          ],
          if (footer != null) ...[
            const SizedBox(height: AppConfig.listCardGap),
            Container(
              padding: const EdgeInsets.only(
                top: AppConfig.listCardGap,
                left: AppConfig.listCardPadX,
                right: AppConfig.listCardPadX,
              ),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: palette.line,
                    width: AppConfig.hairline,
                  ),
                ),
              ),
              child: _Entry(
                card: footer,
                style: body?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One row of a list: the title wrapping on the left with its badges under it,
/// the figure pinned to the top-right.
class _Entry extends StatelessWidget {
  const _Entry({required this.card, required this.style});

  final ReplyCard card;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = Palette.of(context);
    // Tabular digits: figures and clock ranges line up down the column.
    const digits = [FontFeature.tabularFigures()];
    final muted = theme.textTheme.labelLarge?.copyWith(
      color: palette.muted,
      fontFeatures: digits,
    );
    final badge = muted?.copyWith(
      fontSize: AppConfig.listBadgeTextSize,
      height: 1.2,
    );

    Widget pill(String text, TextStyle? textStyle, Color? fill) => Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConfig.listBadgePadX,
        vertical: AppConfig.listBadgePadY,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppConfig.listBadgeRadius),
        border: fill == null
            ? Border.all(color: palette.line, width: AppConfig.hairline)
            : null,
      ),
      child: Text(text, style: textStyle),
    );

    final badges = <Widget>[
      for (final item in card.meta)
        if (item.startsWith('#'))
          pill(item, badge, null)
        else
          Text(item, style: muted),
      if (card.category case final category?)
        pill(
          '@$category',
          badge?.copyWith(color: palette.accent),
          palette.accentSoft,
        ),
      for (final tag in card.tags) pill('#$tag', badge, null),
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // No maxLines and no ellipsis: a long title wraps rather than
              // losing its tail.
              Text(card.title, style: style),
              if (badges.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppConfig.listMetaTop),
                  child: Wrap(
                    spacing: AppConfig.listMetaGap,
                    runSpacing: AppConfig.listMetaRowGap,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: badges,
                  ),
                ),
            ],
          ),
        ),
        if (card.figure case final figure?) ...[
          const SizedBox(width: AppConfig.listFigureGap),
          Text(figure, style: style?.copyWith(fontFeatures: digits)),
        ],
      ],
    );
  }
}
