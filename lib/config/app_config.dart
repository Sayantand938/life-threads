import 'package:material_ui/material_ui.dart';

import '../models/bot.dart';

/// Single source of truth for the literals the UI repeats: copy, bots, the
/// palette with the tones derived from it, and spacing and shape.
abstract final class AppConfig {
  // Copy
  static const appName = 'Life Threads';
  static const botsLabel = 'Bots';
  static const emptyTitle = 'No messages yet.';
  static const composerHint = 'Write a message…';
  static const sendTooltip = 'Send';
  // Shown instead of the app when the database cannot be opened.
  static const storeErrorTitle = 'Could not open the database';
  static const storeErrorHint =
      'Everything is kept in one file in this machine\'s app-support folder. '
      'Check that the folder is writable and the file is not damaged, then '
      'start again.';

  static String emptyHint(Bot bot) => 'Send ${bot.name} a message to start.';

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

  // Shape
  static const bubbleRadius = Radius.circular(18);
  static const bubbleTailRadius = Radius.circular(4);
  static const composerRadius = 26.0;
  static const tileRadius = 10.0;
  static const composerBorderWidth = 1.0;

  // Reply cards: a bot message sits on one, its icon in a chip.
  static const cardRadius = 14.0;
  static const cardPadding = 14.0;
  static const cardGap = 10.0;
  static const iconChipSize = 26.0;
  static const cardRowGap = 11.0;

  // A reply list: a tinted plate on the card holding one two-line entry per row,
  // the figure right-aligned, and the total under a rule.
  static const listPadding = 9.0;
  static const listRowGap = 5.0;
  static const listGap = 8.0;
  // The uppercase micro-label above a settings section.
  static const sectionLabelSize = 10.0;
  static const sectionLabelSpacing = 0.7;

  // Spacing
  static const gutter = 16.0;
  static const bubbleGap = 4.0;
  static const bubblePadding = 11.0;
  static const inlineGap = 12.0;
  static const tightGap = 2.0;

  // Layout
  static const bubbleMaxWidthFactor = 0.76;
  // Narrow screens give a message more of the window: entries need the room.
  static const bubbleMaxWidthFactorNarrow = 0.92;
  static const composerMaxLines = 4;
  static const sendButtonSize = 40.0;
  static const sidebarWidth = 260.0;
  // Below this width the sidebar becomes a drawer.
  static const sidebarBreakpoint = 720.0;
  static const hairline = 1.0;

  // Icons
  static const sendIcon = Icons.send_rounded;
  static const sendIconSize = 18.0;
  static const emptyIcon = Icons.smart_toy_outlined;
  static const emptyIconSize = 40.0;
  static const botAvatarSize = 26.0;
  static const headerAvatarSize = 34.0;

  // Icons a bot may put beside a reply, instead of a character in the text.
  static const startIcon = Icons.play_arrow_rounded;
  static const stopIcon = Icons.stop_rounded;
  static const discardIcon = Icons.delete_outline_rounded;
  static const statusIcon = Icons.timer_outlined;
  static const incomeIcon = Icons.south_west_rounded;
  static const expenseIcon = Icons.north_east_rounded;
  static const addIcon = Icons.add_rounded;
  static const doneIcon = Icons.check_rounded;
  static const replyIconSize = 15.0;

  // Command suggestions above the composer.
  static const paletteMaxHeight = 240.0;
  static const paletteRowPadding = 9.0;

  // Settings screen.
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
  static const settingsIcon = Icons.tune_rounded;
  static const selectedIcon = Icons.check_rounded;
  static const exportIcon = Icons.save_alt_rounded;
  static const importIcon = Icons.file_open_outlined;
  static const backupExtension = 'json';
  // The miniature of a theme: its page, a text dot and an accent dot.
  static const themeSwatchWidth = 38.0;
  static const themeSwatchHeight = 22.0;
  static const themeSwatchDot = 8.0;
  static const swatchRadius = 4.0;
}
