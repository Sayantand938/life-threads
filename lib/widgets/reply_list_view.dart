import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../models/models.dart';
import '../theme/palette.dart';

/// Draws a [ReplyList] inside the reply card, on a tinted plate: one two-line
/// entry per row — the title with its figure on the right, then the details
/// muted underneath — and the day's total under a rule.
///
/// The same layout at every width. A column grid would need five columns on a
/// phone and only line up on a wide window; a card reads either way, wraps its
/// title instead of pushing the labels off the card, and needs no sideways
/// scroller.
class ReplyListView extends StatelessWidget {
  const ReplyListView({required this.list, super.key});

  final ReplyList list;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = Palette.of(context);
    final body = theme.textTheme.labelLarge;
    final muted = body?.copyWith(color: palette.muted);
    final total = body?.copyWith(fontWeight: FontWeight.w700);
    final footer = list.footer;

    Widget entry(ReplyCard card, {TextStyle? style}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(card.title, style: style)),
            if (card.figure case final figure?) ...[
              const SizedBox(width: AppConfig.listGap),
              Text(figure, style: style),
            ],
          ],
        ),
        if (card.meta.isNotEmpty) Text(card.meta.join(' · '), style: muted),
      ],
    );

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConfig.listPadding,
        vertical: AppConfig.listPadding,
      ),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.paper,
        borderRadius: BorderRadius.circular(AppConfig.tileRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, card) in list.cards.indexed)
            Container(
              // Alternate tint, so a wrapped title still reads as one entry.
              color: index.isOdd ? palette.rowTint : null,
              padding: const EdgeInsets.symmetric(
                vertical: AppConfig.listRowGap,
                horizontal: AppConfig.listRowGap / 2,
              ),
              child: entry(
                card,
                style: body?.copyWith(fontWeight: FontWeight.w500),
              ),
            ),
          if (footer != null)
            Container(
              padding: const EdgeInsets.only(
                top: AppConfig.listRowGap,
                left: AppConfig.listRowGap / 2,
                right: AppConfig.listRowGap / 2,
              ),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: palette.border,
                    width: AppConfig.hairline,
                  ),
                ),
              ),
              child: entry(footer, style: total),
            ),
        ],
      ),
    );
  }
}
