import 'package:material_ui/material_ui.dart' show IconData;

import '../models/models.dart';

/// Handles one command. [args] is everything typed after the command word.
typedef BotHandler = List<BotReply> Function(String args, DateTime now);

/// One reply bubble. [icon] is drawn beside the text when the bot wants a
/// symbol that is not a character in the message; [list] draws a list of cards
/// under it instead of padding a string into columns.
class BotReply {
  const BotReply(this.text, {this.icon, this.list});

  final String text;
  final IconData? icon;
  final ReplyList? list;
}

/// One slash command. The manifest is the single source of truth: it drives
/// dispatch, `/help`, the suggestions while typing and the unknown-command
/// reply, so they cannot drift.
class BotCommand {
  const BotCommand(this.name, this.usage, this.help);

  /// Without the slash, e.g. `start`.
  final String name;

  /// How to call it, e.g. `/start <label>`.
  final String usage;

  /// One line for `/help` and for the suggestion list.
  final String help;
}

/// Scaffold shared by every bot: parsing, dispatch, help, suggestions and the
/// fallbacks.
///
/// A new bot subclasses this, declares [commands] and implements one entry in
/// [handlers] per command. Nothing else is needed for it to answer in a chat.
abstract class BotEngine {
  /// Header line of `/help`.
  String get title;

  /// The commands this bot answers, in help order. `/help` is built in.
  List<BotCommand> get commands;

  /// One handler per command, keyed by [BotCommand.name] (`help` excluded —
  /// it is built from [commands]).
  Map<String, BotHandler> get handlers;

  /// Reply to anything that is not a command.
  String get notACommandReply => 'I only take commands. /help lists them.';

  /// Extra paragraph under the command list, when a bot has rules to state.
  String get helpNote => '';

  static const helpCommand = 'help';

  /// Reply when a handler throws. One bug in one command must not cost the user
  /// their message or the window; [ChatThread.say] is what catches it.
  static const failureReply =
      'That command failed on my side — nothing was saved. Try again, or /help.';

  /// Commands every conversation answers itself, because they act on the
  /// messages rather than on a bot's data: no engine implements them, but they
  /// are listed here so `/help` and the suggestions stay complete.
  /// [ChatThread.say] is what runs them.
  static const conversationCommands = <BotCommand>[
    BotCommand('clear', '/clear', 'clear this screen'),
    BotCommand('cls', '/cls', 'same as /clear'),
  ];

  /// What the bot offers: its own commands, then the conversation's.
  List<BotCommand> get allCommands => [...commands, ...conversationCommands];

  /// Rendered from [allCommands], so the list and the help text are one thing.
  String get help {
    final width = allCommands
        .map((command) => command.usage.length)
        .reduce((a, b) => a > b ? a : b);
    return [
      title,
      '',
      for (final command in allCommands)
        '${command.usage.padRight(width)}  ${command.help}',
      if (helpNote.isNotEmpty) ...['', helpNote],
    ].join('\n');
  }

  /// The message with the space some people type after the slash removed, so
  /// `/ stop` and `/stop` are the same command — for dispatch and for hints.
  /// One home for it, so the two cannot disagree.
  static String normalize(String input) =>
      input.trim().replaceFirst(RegExp(r'^/\s+'), '/');

  /// Commands matching what is being typed — offered only while the message is
  /// still one `/word`, and dropped once a command name is complete.
  List<BotCommand> suggest(String input) {
    final text = normalize(input);
    if (!text.startsWith('/') || text.contains(' ')) return const [];
    final query = text.substring(1).toLowerCase();
    if (allCommands.any((command) => command.name == query)) return const [];
    return allCommands
        .where((command) => command.name.startsWith(query))
        .toList();
  }

  /// Parses one user message and returns the reply messages, if any.
  List<BotReply> handle(String input, {required DateTime now}) {
    final text = normalize(input);
    if (!text.startsWith('/')) return [BotReply(notACommandReply)];

    final match = RegExp(r'^/(\w+)').firstMatch(text);
    final name = match?.group(1)?.toLowerCase() ?? '';
    final args = text.substring(match?.end ?? 0).trim();

    if (name == helpCommand) return [BotReply(help)];
    final handler = handlers[name];
    if (handler == null) {
      return [BotReply('Unknown command /$name. /help lists what I do.')];
    }
    return handler(args, now);
  }
}
