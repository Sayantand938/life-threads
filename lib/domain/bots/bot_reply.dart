import '../entities/reply_icon.dart';
import '../entities/reply_list.dart';

/// One reply bubble. [icon] is drawn beside the text when the bot wants a
/// symbol that is not a character in the message; [list] draws a list of cards
/// under it instead of padding a string into columns.
class BotReply {
  const BotReply(this.text, {this.icon, this.list});

  final String text;
  final ReplyIcon? icon;
  final ReplyList? list;
}
