import 'package:material_ui/material_ui.dart' show IconData;

import 'reply_card.dart';

/// A single line of the conversation. [fromMe] decides which side it sits on;
/// [icon] is drawn beside the text when the sender wanted a symbol, and [list]
/// adds a card per entry under the text.
class ChatMessage {
  const ChatMessage(this.text, {this.fromMe = true, this.icon, this.list});

  final String text;
  final bool fromMe;
  final IconData? icon;
  final ReplyList? list;
}
