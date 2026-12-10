import '../repositories/session_store.dart';
import '../entities/entities.dart';
import '../services/ai_client.dart';
import 'ai_bot.dart';
import 'bot_engine.dart';
import 'finance_bot.dart';
import 'time_bot.dart';
import 'todo_bot.dart';

/// The one place that maps a sidebar entry to its engine.
///
/// Adding a bot means: a [BotKind] case, a [BotEngine] subclass, a
/// `BotCatalog.bots` entry, and one line here. A kind with no entry yet
/// answers with `null`, and that thread stays conversation-only.
///
/// The AI Agent additionally needs a way to build its [AiClient] —
/// the concrete HTTP client lives in the application layer, so the
/// caller (the chat screen) passes [aiClient] in and this file never
/// imports it.
BotEngine? engineFor(
  BotKind kind,
  SessionStore sessions, {
  AiClient Function(AiConfig config)? aiClient,
}) => switch (kind) {
  BotKind.timeTracker => TimeBot(sessions),
  BotKind.financeTracker => FinanceBot(sessions),
  BotKind.todoList => TodoBot(sessions),
  BotKind.aiAgent => AiAgentBot(sessions, clientFor: aiClient),
};
