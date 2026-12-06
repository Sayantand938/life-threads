import 'bot.dart';
import 'chat_message.dart';

/// One bot conversation. The bot owns the thread's identity; the messages are
/// local until the business logic lands.
class ChatThread {
  ChatThread(this.bot);

  final Bot bot;
  final messages = <ChatMessage>[];

  String get title => bot.name;
}
