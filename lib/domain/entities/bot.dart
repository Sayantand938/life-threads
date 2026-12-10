/// Which behaviour a sidebar entry runs. The identity and the engine are
/// separate so the sidebar stays pure data.
enum BotKind { timeTracker, financeTracker, todoList, aiAgent }

/// A conversation partner listed in the sidebar. Its [kind] selects the engine
/// that answers slash commands; the rest is presentation.
class Bot {
  const Bot({required this.kind, required this.name, required this.tagline});

  final BotKind kind;
  final String name;
  final String tagline;

  /// Avatar letter, e.g. "T" for "Time Tracker Bot".
  String get initial => name[0];
}
