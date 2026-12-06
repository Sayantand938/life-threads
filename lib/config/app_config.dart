import 'package:material_ui/material_ui.dart';

import '../models/bot.dart';

/// Single source of truth for every literal the UI repeats: copy, bots,
/// palette, spacing and shape. Widgets must not hard-code these values.
abstract final class AppConfig {
  // Copy
  static const appName = 'Life Threads';
  static const botsLabel = 'Bots';
  static const emptyTitle = 'No messages yet.';
  static const composerHint = 'Write a message…';
  static const sendTooltip = 'Send';

  static String emptyHint(Bot bot) => 'Send ${bot.name} a message to start.';

  // Bots listed in the sidebar. Behaviour arrives with the business logic.
  static const bots = <Bot>[
    Bot(name: 'Time Tracker Bot', tagline: 'Where your hours go'),
    Bot(name: 'Finance Tracker Bot', tagline: 'Where your money goes'),
  ];

  // Palette
  static const ink = Color(0xFF2E2A26);
  static const paper = Color(0xFFF7F2E9);
  static const accent = Color(0xFFB8613E);
  static const incomingBubble = Color(0xFFEDE4D6);
  static const outgoingBubble = ink;
  static const composerSurface = Colors.white;
  static const sidebarSurface = Color(0xFFF2ECE0);

  // Shape
  static const bubbleRadius = Radius.circular(18);
  static const bubbleTailRadius = Radius.circular(4);
  static const composerRadius = 26.0;
  static const tileRadius = 10.0;
  static const composerBorderWidth = 1.0;

  // Spacing
  static const gutter = 16.0;
  static const bubbleGap = 4.0;

  // Layout
  static const bubbleMaxWidthFactor = 0.76;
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
}
