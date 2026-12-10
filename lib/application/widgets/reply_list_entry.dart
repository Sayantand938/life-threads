import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../domain/entities/entities.dart';
import '../theme/palette.dart';

/// One row of a list: the title wrapping on the left with its meta line and
/// label pills under it, the figure pinned to the top-right.
///
/// The meta ([ReplyCard.meta]: an entry's `#id`, its clock range, a todo's
/// state) is one muted line — `#6 · 21:21-21:22` — never pills: a pill reads
/// as a `#tag`, and an id is not a tag. Only the real labels are pills, the
/// `@category` filled with the accent wash and each `#tag` outlined.
class ReplyListEntry extends StatelessWidget {
  const ReplyListEntry({
    required this.card,
    required this.style,
    this.isFooter = false,
    super.key,
  });

  final ReplyCard card;
  final TextStyle? style;

  /// The list's total: its figure is ink and bold where an entry's is muted,
  /// so the eye lands on the band's number first.
  final bool isFooter;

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
    final figureStyle = isFooter
        ? style?.copyWith(fontWeight: FontWeight.w700, fontFeatures: digits)
        : style?.copyWith(
            color: palette.muted,
            fontWeight: FontWeight.w600,
            fontFeatures: digits,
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

    // A running timer's title carries "(running)" from the bot; drawn here it
    // is a status pill in the meta row, not part of the label being timed.
    const runningSuffix = ' (running)';
    final running = !isFooter && card.title.endsWith(runningSuffix);
    final title = running
        ? card.title.substring(0, card.title.length - runningSuffix.length)
        : card.title;

    final badges = <Widget>[
      if (card.meta.isNotEmpty) Text(card.meta.join(' · '), style: muted),
      if (running)
        pill(
          'running',
          badge?.copyWith(color: palette.accent, fontWeight: FontWeight.w600),
          palette.accentSoft,
        ),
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
              Text(title, style: style),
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
          Text(figure, style: figureStyle),
        ],
      ],
    );
  }
}
