import '../../entities/reply_icon.dart';
import '../../repositories/session_store.dart';
import '../bot_reply.dart';

/// `/undo` in every bot: the last destructive action, or nothing. The closure
/// already refuses (a `/stop` cannot be undone under a running timer), which is
/// the one case where the reply is not about the undo itself.
BotReply undoLast(SessionStore store) {
  final last = store.undo.take();
  if (last == null) return const BotReply('Nothing to undo.');
  final done = last.restore();
  if (done == null) {
    return const BotReply('Something is running — /stop it first.');
  }
  return BotReply('Undid ${last.what} — $done.', icon: ReplyIcon.undo);
}
