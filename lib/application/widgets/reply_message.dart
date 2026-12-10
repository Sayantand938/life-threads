import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../domain/entities/entities.dart';
import '../theme/app_icons.dart';
import '../theme/palette.dart';
import 'copy_json_button.dart';
import 'reply_list_view.dart';

/// The bot side of a card: icon chip, text, and the list when there is one.
class ReplyMessage extends StatelessWidget {
  const ReplyMessage({required this.message, super.key});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final list = message.list;
    final palette = Palette.of(context);
    final theme = Theme.of(context);
    // A list's line is its section label — the day, the range, the count —
    // naming the sheet under it, so it is set small and semibold in the muted
    // tone instead of at body size competing with the entries.
    final text = Text(
      message.text,
      style: list == null
          ? theme.textTheme.bodyLarge
          : theme.textTheme.labelLarge?.copyWith(
              color: palette.muted,
              fontWeight: FontWeight.w600,
            ),
    );
    final icon = message.icon;
    // A list carries its day as JSON, so its header gets the copy button.
    final head = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(child: text),
        if (list != null) CopyJsonButton(list: list),
      ],
    );
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        head,
        if (list != null)
          Padding(
            padding: const EdgeInsets.only(top: AppConfig.cardGap),
            child: ReplyListView(list: list),
          ),
      ],
    );
    if (icon == null) return body;
    return Row(
      mainAxisSize: MainAxisSize.min,
      // Centred, so a one-line reply and a taller list reply both keep their
      // icon on the card's middle line instead of hanging from the top.
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: AppConfig.iconChipSize,
          height: AppConfig.iconChipSize,
          margin: const EdgeInsets.only(right: AppConfig.cardGap),
          decoration: BoxDecoration(
            color: palette.accentSoft,
            shape: BoxShape.circle,
          ),
          child: Icon(
            AppIcons.reply(icon),
            size: AppConfig.replyIconSize,
            color: palette.accent,
          ),
        ),
        Flexible(child: body),
      ],
    );
  }
}
