import 'package:flutter_test/flutter_test.dart';
import 'package:life_threads/life_threads.dart';

/// A bot written only against the scaffold — this is the shape a new bot takes.
class _EchoBot extends BotEngine {
  @override
  String get title => 'Echo';

  @override
  List<BotCommand> get commands => const [
    BotCommand('ping', '/ping <text>', 'echo the text back'),
    BotCommand('help', '/help', 'this message'),
  ];

  @override
  Map<String, BotHandler> get handlers => {
    'ping': (args, now) => [
      BotReply('pong: ${args.isEmpty ? 'nothing' : args}'),
    ],
  };
}

List<String> texts(List<BotReply> replies) =>
    replies.map((reply) => reply.text).toList();

/// A bot whose only command throws — what a bug in a handler looks like.
class _BrokenBot extends BotEngine {
  @override
  String get title => 'Broken';

  @override
  List<BotCommand> get commands => const [
    BotCommand('boom', '/boom', 'throw a wobbly'),
  ];

  @override
  Map<String, BotHandler> get handlers => {
    'boom': (args, now) => throw StateError('handler bug'),
  };
}

void main() {
  final now = DateTime(2026, 12, 6, 9, 30);

  test('the scaffold parses, dispatches and falls back', () {
    final bot = _EchoBot();

    expect(texts(bot.handle('/ping hi there', now: now)), ['pong: hi there']);
    expect(texts(bot.handle('  /PING   spaced  ', now: now)), ['pong: spaced']);
    expect(texts(bot.handle('/ping', now: now)), ['pong: nothing']);
    expect(texts(bot.handle('hello', now: now)), [bot.notACommandReply]);
    expect(
      texts(bot.handle('/nope', now: now)).single,
      contains('Unknown command /nope'),
    );
  });

  test('suggestions follow the word being typed, then stand down', () {
    final bot = _EchoBot();

    // the conversation's own commands are advertised too
    expect(bot.suggest('/').map((c) => c.name), [
      'ping',
      'help',
      'clear',
      'cls',
    ]);
    expect(bot.suggest('/pi').map((c) => c.name), ['ping']);
    expect(bot.suggest('/HEL').map((c) => c.name), ['help']);
    // a finished command name and arguments both mean: no suggestions
    expect(bot.suggest('/ping'), isEmpty);
    expect(bot.suggest('/ping hi'), isEmpty);
    expect(bot.suggest('hello'), isEmpty);
    expect(bot.suggest(''), isEmpty);
  });

  test('help is rendered from the command manifest', () {
    final bot = _EchoBot();
    final help = bot.handle('/help', now: now).single.text;

    expect(help, startsWith('Echo'));
    expect(help, contains('/ping <text>'));
    expect(help, contains('echo the text back'));
    expect(help, contains('/help'));
  });

  test('every bot answers every command it advertises', () {
    final store = SqliteSessionStore.memory();
    final bots = <BotEngine>[
      TimeBot(store),
      FinanceBot(store),
      TodoBot(store),
      // the AI Agent advertises only /help, so its parity is empty = empty
      AiAgentBot(store),
    ];

    for (final bot in bots) {
      final advertised = bot.commands
          .map((command) => command.name)
          .where((name) => name != BotEngine.helpCommand)
          .toSet();

      // no command without a handler, no handler without a command
      expect(bot.handlers.keys.toSet(), advertised, reason: bot.title);
      // and help documents exactly those commands
      for (final command in bot.commands) {
        expect(bot.help, contains(command.usage), reason: bot.title);
      }
    }
  });

  test('a handler that throws costs neither the message nor the window', () {
    final thread = ChatThread(
      const Bot(kind: BotKind.todoList, name: 'Broken Bot', tagline: 'crashes'),
      engine: _BrokenBot(),
    );

    expect(() => thread.say('/boom', now: now), returnsNormally);

    // the message stays, and one apology follows it instead of a traceback
    expect(thread.messages.map((message) => message.text), [
      '/boom',
      BotEngine.failureReply,
    ]);
    expect(thread.messages.last.fromMe, isFalse);
  });

  test('the space some people type after the slash is not the command', () {
    final bot = _EchoBot();

    expect(texts(bot.handle('/ ping hi', now: now)), ['pong: hi']);
    expect(texts(bot.handle('/ping hi', now: now)), ['pong: hi']);
    // the hints normalise the same way, so they cannot drift from dispatch
    expect(bot.suggest('/ pi').map((command) => command.name), ['ping']);

    final thread = ChatThread(
      const Bot(kind: BotKind.todoList, name: 'Echo Bot', tagline: 'echoes'),
      engine: bot,
    );
    thread.say('/ ping hi', now: now);
    expect(thread.messages, hasLength(2));
    thread.say('/ clear', now: now);
    expect(thread.messages, isEmpty);
  });

  test('time helpers read like a human wrote them', () {
    expect(BotText.clock(DateTime(2026, 12, 6, 9, 5)), '09:05');
    expect(BotText.day(DateTime(2026, 1, 2, 23, 59)), '2026-01-02');
    expect(BotText.duration(const Duration(minutes: 65)), '1h 05m');
    expect(BotText.duration(const Duration(seconds: 40)), '0m');
    expect(BotText.durationShort(const Duration(minutes: 65)), '1:05');
    expect(
      BotText.sameDay(DateTime(2026, 12, 6, 1), DateTime(2026, 12, 6, 23)),
      isTrue,
    );
  });
}
