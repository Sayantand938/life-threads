import '../entities/bot.dart';

/// The bots listed in the sidebar. The kind picks the engine that answers
/// (see `bot_registry.dart`); the rest of each entry is presentation.
abstract final class BotCatalog {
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
    Bot(
      kind: BotKind.aiAgent,
      name: 'AI Agent Bot',
      tagline: 'Say it in plain words',
    ),
  ];

  static String emptyHint(Bot bot) => switch (bot.kind) {
    BotKind.aiAgent =>
      'Write normally — "I spent 250 on coffee" — and the AI turns it '
          'into the right bot\'s commands. Setup: Settings → AI Agent.',
    _ => 'Send ${bot.name} a message to get started.',
  };
}
