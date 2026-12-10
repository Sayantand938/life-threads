import 'package:material_ui/material_ui.dart';

import '../../domain/entities/bot.dart';
import '../../domain/entities/reply_icon.dart';

/// Every [IconData] the UI draws, in one place. The domain never sees these:
/// it names a [ReplyIcon] instead, and this file is the one translation.
abstract final class AppIcons {
  static const brand = Icons.subject_rounded;
  static const menu = Icons.menu_rounded;
  static const send = Icons.arrow_upward_rounded;
  static const settings = Icons.tune_rounded;
  static const back = Icons.arrow_back_rounded;
  static const selected = Icons.check_rounded;
  static const modeSystem = Icons.brightness_auto_rounded;
  static const modeLight = Icons.light_mode_rounded;
  static const modeDark = Icons.dark_mode_rounded;
  static const export = Icons.save_alt_rounded;
  static const import = Icons.file_open_outlined;
  static const copy = Icons.copy_rounded;
  static const copied = Icons.check_rounded;
  static const ai = Icons.auto_awesome_rounded;
  static const showKey = Icons.visibility_rounded;
  static const hideKey = Icons.visibility_off_rounded;
  static const testConnection = Icons.link_rounded;

  /// The empty state's plate per bot, as the design draws it.
  static IconData emptyFor(BotKind kind) => switch (kind) {
    BotKind.timeTracker => Icons.schedule_rounded,
    BotKind.financeTracker => Icons.credit_card_rounded,
    BotKind.todoList => Icons.check_box_outlined,
    BotKind.aiAgent => Icons.auto_awesome_rounded,
  };

  /// The glyph a bot reply carries beside its text.
  static IconData reply(ReplyIcon icon) => switch (icon) {
    ReplyIcon.ai => Icons.auto_awesome_rounded,
    ReplyIcon.start => Icons.play_arrow_rounded,
    ReplyIcon.stop => Icons.stop_rounded,
    ReplyIcon.discard => Icons.delete_outline_rounded,
    ReplyIcon.status => Icons.timer_outlined,
    ReplyIcon.income => Icons.south_west_rounded,
    ReplyIcon.expense => Icons.north_east_rounded,
    ReplyIcon.add => Icons.add_rounded,
    ReplyIcon.edit => Icons.edit_outlined,
    ReplyIcon.done => Icons.check_rounded,
    ReplyIcon.undo => Icons.history_rounded,
    ReplyIcon.reopen => Icons.replay_rounded,
    ReplyIcon.undone => Icons.undo_rounded,
  };
}
