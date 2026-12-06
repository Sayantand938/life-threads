import 'package:material_ui/material_ui.dart';

import '../models/bot.dart';

/// Single source of truth for the literals the UI repeats: copy, bots, spacing
/// and shape. Colours live in `theme/palette.dart`.
abstract final class AppConfig {
  // Copy
  static const appName = 'Life Threads';
  static const botsLabel = 'Bots';
  static const emptyTitle = 'No messages yet';
  static const composerHint = 'Write a message…';
  static const sendTooltip = 'Send';
  // Shown instead of the app when the database cannot be opened.
  static const storeErrorTitle = 'Could not open the database';
  static const storeErrorHint =
      'Everything is kept in one file in this machine\'s app-support folder. '
      'Check that the folder is writable and the file is not damaged, then '
      'start again.';

  static String emptyHint(Bot bot) =>
      'Send ${bot.name} a message to get started.';

  // Bots listed in the sidebar. The kind picks the engine that answers.
  static const bots = <Bot>[
    Bot(
      kind: BotKind.timeTracker,
      name: 'Time Tracker Bot',
      tagline: 'Where your hours go',
    ),
    Bot(
      kind: BotKind.financeTracker,
      name: 'Finance Tracker Bot',
      tagline: 'Where your money goes',
    ),
    Bot(
      kind: BotKind.todoList,
      name: 'Todo List Bot',
      tagline: 'What is left to do',
    ),
  ];

  // Money is stored in minor units; only this symbol is a display choice.
  static const currency = '₹';

  // Shell
  static const sidebarWidth = 300.0;
  static const hairline = 1.0;
  // Below this width the sidebar becomes a strip across the top.
  static const sidebarBreakpoint = 760.0;
  // Inset of the floating header and settings button from the pane's corners.
  static const floatingInset = 16.0;
  static const pageInset = 24.0;
  // A narrow window pulls the chrome in closer.
  static const narrowInset = 12.0;
  // Sidebar
  static const sidebarPadding = 12.0;
  static const brandPadX = 8.0;
  static const brandTop = 4.0;
  static const brandBottom = 20.0;
  static const brandMarkSize = 28.0;
  static const brandMarkRadius = 8.0;
  static const brandMarkIconSize = 16.0;
  // A rounded plate: a sidebar row, a reply list, a settings row.
  static const tileRadius = 10.0;
  static const botRowPadX = 10.0;
  static const botRowPadY = 9.0;
  static const botRowGap = 2.0;
  static const botAvatarSize = 34.0;
  static const headerAvatarSize = 36.0;

  // Floating pill header
  static const headPadLeft = 6.0;
  static const headPadRight = 20.0;
  static const headPadY = 6.0;
  static const headGap = 10.0;
  // Room above the message list so the newest message never hides behind it.
  static const threadPaddingTop = 76.0;
  // Air under the newest message, on top of the composer's own height, when the
  // list is scrolled to the bottom.
  static const threadPaddingBottom = 28.0;
  // How far each backdrop fade reaches past the floating chrome it sits behind.
  static const edgeFade = 44.0;
  // The floating settings button and the settings page's back button.
  static const fabSize = 48.0;
  static const fabIconSize = 18.0;

  // Empty state
  static const emptyArtSize = 56.0;
  static const emptyArtRadius = 14.0;
  static const emptyIconSize = 26.0;
  static const emptyArtGap = 18.0;

  // Composer
  static const composerMaxWidth = 820.0;
  static const composerRadius = 12.0;
  // The composer floats over the conversation; this is the room it takes until
  // the first frame measures the field's real height.
  static const composerDefaultHeight =
      composerBottom + sendButtonSize + composerPadY * 2;
  static const composerPadX = 18.0;
  static const composerPadY = 6.0;
  static const composerGutter = 28.0;
  static const composerBottom = 24.0;
  // The field is 16 on a phone: below that, a web view zooms the page in on
  // focus and the conversation jumps.
  static const composerTextSize = 14.5;
  static const composerTextSizeNarrow = 16.0;
  static const composerMaxLines = 4;
  static const sendButtonSize = 36.0;
  static const sendButtonRadius = 9.0;
  static const sendIconSize = 18.0;

  // Command suggestions, floating above the composer
  static const menuMaxHeight = 312.0;
  static const menuRadius = 12.0;
  static const menuBorderWidth = 2.0;
  static const menuRowHeight = 52.0;
  static const menuRowPadX = 20.0;
  static const menuColumnGap = 24.0;
  static const menuGap = 10.0;

  // Reply cards: a bot message sits on one, its icon in a chip.
  static const cardRadius = 14.0;
  static const cardPadding = 14.0;
  static const cardGap = 10.0;
  static const iconChipSize = 26.0;
  static const cardRowGap = 11.0;

  // A reply list: the day's plate holds one stacked card per entry — the title
  // wrapping on the left, the figure pinned top-right, the badges under it —
  // and the day's total under a rule.
  static const listPadding = 9.0;
  static const listCardGap = 6.0;
  static const listFigureGap = 12.0;
  static const listCardPadX = 12.0;
  static const listCardPadY = 10.0;
  static const listMetaTop = 4.0;
  static const listMetaGap = 6.0;
  static const listMetaRowGap = 4.0;
  static const listBadgePadX = 6.0;
  static const listBadgePadY = 2.0;
  static const listBadgeRadius = 6.0;
  static const listBadgeTextSize = 11.0;

  // The copy-JSON button on a list's header: an icon that turns into a check
  // for a moment once the day is on the clipboard.
  static const copyIcon = Icons.copy_rounded;
  static const copiedIcon = Icons.check_rounded;
  static const copyIconSize = 15.0;
  static const copyTooltip = 'Copy JSON';
  static const copiedTooltip = 'Copied';
  static const copyFeedback = Duration(milliseconds: 1600);

  // Message bubbles
  static const bubbleRadius = Radius.circular(18);
  static const bubbleTailRadius = Radius.circular(4);
  static const bubbleMaxWidthFactor = 0.76;
  // Narrow screens give a message more of the window: entries need the room.
  static const bubbleMaxWidthFactorNarrow = 0.92;

  // Spacing
  static const gutter = 16.0;
  static const bubbleGap = 4.0;
  static const bubblePadding = 11.0;
  static const inlineGap = 12.0;
  static const tightGap = 2.0;

  // Settings
  static const settingsMaxWidth = 680.0;
  static const settingsTopPadding = 104.0;
  static const settingsBottomPadding = 64.0;
  static const settingsBlockGap = 44.0;
  static const settingsRowHeight = 60.0;
  static const settingsRowRadius = 12.0;
  static const settingsRowBorderWidth = 2.0;
  static const settingsRowPadLeft = 14.0;
  static const settingsRowPadRight = 20.0;
  static const themeRowGap = 8.0;
  static const swatchWidth = 52.0;
  static const swatchHeight = 32.0;
  static const swatchRadius = 8.0;
  static const swatchDot = 10.0;
  static const swatchDotGap = 6.0;
  static const buttonHeight = 48.0;
  static const buttonRadius = 12.0;
  static const actionGap = 12.0;

  // Icons
  static const brandIcon = Icons.subject_rounded;
  static const menuIcon = Icons.menu_rounded;
  static const sendIcon = Icons.arrow_upward_rounded;
  static const settingsIcon = Icons.tune_rounded;
  static const backIcon = Icons.arrow_back_rounded;
  static const selectedIcon = Icons.check_rounded;
  static const selectedIconSize = 18.0;
  static const exportIcon = Icons.save_alt_rounded;
  static const importIcon = Icons.file_open_outlined;

  /// The empty state's plate per bot, as the design draws it.
  static IconData emptyIcon(BotKind kind) => switch (kind) {
    BotKind.timeTracker => Icons.schedule_rounded,
    BotKind.financeTracker => Icons.credit_card_rounded,
    BotKind.todoList => Icons.check_box_outlined,
  };

  // Icons a bot may put beside a reply, instead of a character in the text.
  static const startIcon = Icons.play_arrow_rounded;
  static const stopIcon = Icons.stop_rounded;
  static const discardIcon = Icons.delete_outline_rounded;
  static const statusIcon = Icons.timer_outlined;
  static const incomeIcon = Icons.south_west_rounded;
  static const expenseIcon = Icons.north_east_rounded;
  static const addIcon = Icons.add_rounded;
  static const editIcon = Icons.edit_outlined;
  static const doneIcon = Icons.check_rounded;
  static const undoIcon = Icons.history_rounded;
  static const reopenIcon = Icons.replay_rounded;
  static const undoneIcon = Icons.undo_rounded;
  static const replyIconSize = 15.0;

  // Settings copy
  static const settingsTitle = 'Settings';
  static const settingsTooltip = 'Settings';
  static const themeSectionTitle = 'Theme';
  static const themeSectionHint =
      'Applies everywhere, and is remembered on this device.';
  static const backupSectionTitle = 'Backup';
  static const backupSectionHint =
      'Exports every session, entry, task and label to one JSON file. Importing '
      'replaces everything stored now.';
  static const exportLabel = 'Export';
  static const importLabel = 'Import';
  static const replaceTitle = 'Replace all data?';
  static const replaceBody =
      'Everything stored now is deleted and replaced by the backup. This cannot '
      'be undone.';
  static const cancelLabel = 'Cancel';
  static const replaceLabel = 'Replace';
  static const backupExtension = 'json';
}
