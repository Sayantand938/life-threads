/// A single line of the conversation. Everything the user sends is [fromMe]
/// for now; incoming messages arrive when a backend is wired up.
class ChatMessage {
  const ChatMessage(this.text, {this.fromMe = true});

  final String text;
  final bool fromMe;
}
