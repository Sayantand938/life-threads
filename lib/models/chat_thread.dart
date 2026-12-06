import '../bots/bot_engine.dart';
import 'bot.dart';
import 'chat_message.dart';

/// One bot conversation. The bot owns the thread's identity, [engine] its
/// behaviour; a thread without an engine is conversation-only.
class ChatThread {
  ChatThread(this.bot, {this.engine});

  final Bot bot;
  final BotEngine? engine;
  final messages = <ChatMessage>[];

  String get title => bot.name;

  /// Commands the conversation answers itself, before the engine sees them.
  /// `/clear` and its short form `/cls` empty the thread; neither is a bot
  /// command, so nothing reaches storage.
  static const clearWords = {'clear', 'cls'};

  /// Appends [text] and the replies it earns. Messages live in memory only.
  void say(String text, {required DateTime now}) {
    if (clearWords.contains(leadingCommand(text))) {
      messages.clear();
      return;
    }
    messages.add(ChatMessage(text));
    // A handler that throws would otherwise escape into the screen's send
    // callback, taking the reply and the composer's clear with it.
    final replies = _repliesTo(text, now);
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

  /// The engine's replies, or the one apology when its handler threw.
  List<BotReply> _repliesTo(String text, DateTime now) {
    try {
      return engine?.handle(text, now: now) ?? const [];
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
