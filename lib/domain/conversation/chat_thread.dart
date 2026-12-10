import '../bots/ai_bot.dart';
import '../bots/bot_engine.dart';
import '../entities/bot.dart';
import '../entities/chat_message.dart';

/// The callback shape the composer screen passes (its `VoidCallback`
/// is the same thing) — spelled out here so the domain stays free of
/// Flutter and can be driven from the headless CLI in `bin/`.
typedef VoidCallback = void Function();

/// One bot conversation. The bot owns the thread's identity, [engine] its
/// behaviour; a thread without an engine is conversation-only.
class ChatThread {
  ChatThread(this.bot, {this.engine, this.aiEngine});

  final Bot bot;
  final BotEngine? engine;

  /// The AI Agent, when this thread is not its own: a message starting
  /// with `@ai` is handed to it (with the prefix stripped) and its
  /// replies land here, so plain words work in every thread.
  final BotEngine? aiEngine;

  final messages = <ChatMessage>[];

  String get title => bot.name;

  /// Commands the conversation answers itself, before the engine sees them.
  /// `/clear` and its short form `/cls` empty the thread; neither is a bot
  /// command, so nothing reaches storage.
  static const clearWords = {'clear', 'cls'};

  /// Appends [text] and the replies it earns. Messages live in memory only.
  void say(String text, {required DateTime now}) {
    if (_begin(text)) return;
    _append(_repliesTo(text, now));
  }

  /// The async twin of [say], for engines that wait on something (the AI
  /// Agent waits on a model). [onUserAdded] fires the moment the user's
  /// bubble is in — before the wait — so the screen can repaint and show
  /// the message at once instead of after the reply.
  Future<void> sayAsync(
    String text, {
    required DateTime now,
    VoidCallback? onUserAdded,
  }) async {
    if (_begin(text, onUserAdded)) return;
    _append(await _repliesToAsync(text, now));
  }

  /// Adds the user's bubble — or empties the thread for `/clear`.
  /// Returns true when a clear command was handled.
  bool _begin(String text, [VoidCallback? onUserAdded]) {
    if (clearWords.contains(leadingCommand(text))) {
      messages.clear();
      return true;
    }
    messages.add(ChatMessage(text));
    onUserAdded?.call();
    return false;
  }

  void _append(List<BotReply> replies) {
    for (final reply in replies) {
      messages.add(
        ChatMessage(
          reply.text,
          fromMe: false,
          icon: reply.icon,
          list: reply.list,
        ),
      );
    }
  }

  /// Which engine answers [text], and with what text: the AI Agent gets
  /// the whole message in its own thread, and the `@ai`-stripped message
  /// in any other; everybody else gets the message as typed.
  ({BotEngine? engine, String text}) _route(String text) {
    if (engine?.acceptsPlainText ?? false) return (engine: engine, text: text);
    final aiText = aiEngine?.acceptsPlainText ?? false
        ? AiAgentBot.aiRequest(text)
        : null;
    if (aiText != null) return (engine: aiEngine, text: aiText);
    return (engine: engine, text: text);
  }

  /// The engine's replies, or the one apology when its handler threw.
  List<BotReply> _repliesTo(String text, DateTime now) {
    try {
      final route = _route(text);
      return route.engine?.handle(route.text, now: now) ?? const [];
    } catch (_) {
      return const [BotReply(BotEngine.failureReply)];
    }
  }

  /// The async version: an [AiException] is already a user sentence by
  /// the time it reaches a reply; anything else gets the one apology.
  Future<List<BotReply>> _repliesToAsync(String text, DateTime now) async {
    try {
      final route = _route(text);
      final engine = route.engine;
      if (engine == null) return const [];
      return await engine.handleAsync(route.text, now: now);
    } catch (_) {
      return const [BotReply(BotEngine.failureReply)];
    }
  }

  /// The bare name of a leading slash command, e.g. `clear` for `/clear now`,
  /// or null when [text] does not open with one.
  static String? leadingCommand(String text) =>
      RegExp(r'^/(\w+)')
          .firstMatch(BotEngine.normalize(text))
          ?.group(1)
          ?.toLowerCase();
}
