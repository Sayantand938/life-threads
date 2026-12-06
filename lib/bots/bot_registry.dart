import '../data/session_store.dart';
import '../models/models.dart';
import 'bot_engine.dart';
import 'finance_bot.dart';
import 'time_bot.dart';
import 'todo_bot.dart';

/// The one place that maps a sidebar entry to its engine.
///
/// Adding a bot means: a [BotKind], a [BotEngine] subclass, an `AppConfig.bots`
/// entry, and one line here. A kind with no entry yet answers with `null`, and
/// that thread stays conversation-only.
BotEngine? engineFor(BotKind kind, SessionStore sessions) => switch (kind) {
  BotKind.timeTracker => TimeBot(sessions),
  BotKind.financeTracker => FinanceBot(sessions),
  BotKind.todoList => TodoBot(sessions),
};
