import 'dart:convert';

import '../../core/formatting/bot_text.dart';
import '../entities/ai_config.dart';
import '../entities/reply_icon.dart';
import '../entities/taxonomy.dart';
import '../repositories/session_store.dart';
import '../services/ai_client.dart';
import 'bot_engine.dart';
import 'finance_bot.dart';
import 'time_bot.dart';
import 'todo_bot.dart';

/// The AI Agent: plain words in, the other bots' commands out.
///
/// The user writes normally — "I spent 250 on coffee", "start timing
/// homework @study", "what did I spend yesterday?" — and a model at any
/// OpenAI-compatible endpoint translates that into slash commands for the
/// Time, Finance and Todo bots. This bot then runs those commands itself,
/// over the same store, and shows both the translation and the bots'
/// own replies, so nothing the model does is hidden.
///
/// The model is given every bot's `/help` text (built from the same
/// manifests the users see, so the prompt cannot drift from the real
/// syntax), the current `#tag`/`@category` registry and what is running
/// now. It must answer with a small JSON plan; anything else it says is
/// treated as a plain reply to the user, and lines starting with `/` are
/// still picked up as commands. The network itself is behind [AiClient]
/// (see `lib/domain/services/ai_client.dart`); this bot never imports one.
class AiAgentBot extends BotEngine {
  AiAgentBot(this._store, {this.clientFor});

  final SessionStore _store;

  /// Builds the client for one call, from the settings as they are right
  /// now — so changing Settings takes effect on the next message, with no
  /// restart. Null when no client was wired at all.
  final AiClient Function(AiConfig config)? clientFor;

  /// The three bots the agent delegates to: one instance each for the
  /// life of the agent, all over the one store (so `/undo` stays shared).
  late final _time = TimeBot(_store);
  late final _finance = FinanceBot(_store);
  late final _todo = TodoBot(_store);

  /// How many commands one message may turn into. A runaway plan fills
  /// the chat, not the database — handlers validate every argument — but
  /// ten is far past any one sentence's honest translation.
  static const maxCommands = 10;

  /// The leading `@ai` a message in any thread can carry to reach the
  /// agent: `@ai spent 250 on coffee`, `@AI: …`. Returns what follows it,
  /// or null when the message is not addressed to the agent.
  static String? aiRequest(String text) {
    final trimmed = text.trim();
    final match = RegExp(
      r'^@ai\b\s*:?\s*',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (match == null) return null;
    return trimmed.substring(match.end);
  }

  @override
  String get title => 'AI Agent';

  @override
  bool get acceptsPlainText => true;

  @override
  String get notACommandReply =>
      'Write in plain words — "I spent 250 on coffee", "add a task to '
      'call mum @home" — and I will turn it into the right bot\'s commands. '
      'Settings → AI Agent holds the setup.';

  @override
  List<BotCommand> get commands => const [
    BotCommand('help', '/help', 'this message'),
  ];

  @override
  Map<String, BotHandler> get handlers => const {};

  @override
  String get helpNote =>
      'No commands to learn here: write normally and the AI translates.\n'
      'Try "I spent 250 on coffee #food", "stop the timer", "add call the\n'
      'bank @errands", or "how much did I spend yesterday?". The same works\n'
      'in any other thread by starting the message with @ai.\n'
      'Set the endpoint, key and model under Settings → AI Agent.';

  @override
  Future<List<BotReply>> handleAsync(
    String input, {
    required DateTime now,
  }) async {
    final text = input.trim();
    if (text.isEmpty) return [BotReply(notACommandReply)];

    // A slash command typed into this thread is answered locally — /help
    // above all must not cost a network call.
    if (text.startsWith('/')) return handle(text, now: now);

    final config = AiConfig.fromSettings(_store.setting);
    final problem = config.problem;
    if (problem != null || clientFor == null) {
      return [
        BotReply(
          problem ??
              'The AI Agent has no client to talk with. '
                  'Settings → AI Agent holds the setup.',
        ),
      ];
    }

    final String raw;
    try {
      raw = await clientFor!(config)
          .complete(system: _systemPrompt(config, now), user: text);
    } on AiException catch (error) {
      return [
        BotReply(
          'AI call failed: ${error.message}\n'
          'Nothing was changed. Check Settings → AI Agent and try again.',
          icon: ReplyIcon.ai,
        ),
      ];
    } catch (_) {
      // No raw exception text here: some exceptions print the data they
      // were carrying — the request, system prompt included — and the
      // chat is not the place for either. [AiException]s above already
      // carry the user-facing sentence.
      return const [
        BotReply(
          'AI call failed in an unexpected way.\n'
          'Nothing was changed. Check Settings → AI Agent and try again.',
          icon: ReplyIcon.ai,
        ),
      ];
    }

    return _execute(_parse(raw), now);
  }

  /// Runs a parsed plan: steps (with the translation shown first, so the
  /// user sees exactly what the model asked for), then the bots' own
  /// replies, then the model's closing words if it wrote any.
  List<BotReply> _execute(_AiPlan plan, DateTime now) {
    final replies = <BotReply>[];
    if (plan.steps.isNotEmpty) {
      replies.add(
        BotReply(
          plan.steps.map((step) => 'AI → ${step.command}').join('\n'),
          icon: ReplyIcon.ai,
        ),
      );
      for (final step in plan.steps) {
        try {
          replies.addAll(step.bot.handle(step.command, now: now));
        } catch (_) {
          replies.add(const BotReply(BotEngine.failureReply));
        }
      }
    }
    if (plan.reply.isNotEmpty) {
      replies.add(BotReply(plan.reply, icon: ReplyIcon.ai));
    }
    if (replies.isEmpty) {
      replies.add(
        const BotReply(
          'The AI gave me nothing I can run — no commands, no words. '
          'Try saying it another way.',
        ),
      );
    }
    return replies;
  }

  /// The standing instruction: who the agent is, what the bots accept
  /// (their own `/help`, verbatim), the label registry as it stands, and
  /// the rules that keep a plan honest.
  String _systemPrompt(AiConfig config, DateTime now) {
    final tags = _store.labels(Taxonomy.tag).map((l) => '#${l.name}').join(' ');
    final categories = _store
        .labels(Taxonomy.category)
        .map((l) => '@${l.name}')
        .join(' ');
    final running = _store.running();
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    return [
      'You are the AI Agent inside Life Threads, a personal tracker app. '
          'The user writes in plain words; you translate the message into '
          'commands for the app\'s three bots and let the app run them. '
          'You never see or invent data yourself: anything the user asks '
          'to look up ("how much did I spend?") becomes a /list or '
          '/summary command whose real answer the app shows.',
      '',
      'Right now it is ${weekdays[now.weekday - 1]} ${BotText.day(now)} '
          '${BotText.clock(now)} (local time).',
      running == null
          ? 'No timer is running.'
          : 'Running now: "${running.label}" since '
                '${BotText.clock(running.start)}.',
      tags.isEmpty && categories.isEmpty
          ? 'No #tags or @categories exist yet (one written in a command '
                'is created automatically).'
          : 'Existing labels — reuse these names: '
                '${[if (categories.isNotEmpty) categories, if (tags.isNotEmpty) tags].join(' ')}.',
      '',
      '=== TIME TRACKER (bot: "time") ===',
      _time.help,
      '',
      '=== FINANCE TRACKER (bot: "finance") ===',
      _finance.help,
      '',
      '=== TODO LIST (bot: "todo") ===',
      _todo.help,
      '',
      'Rules:',
      '- Answer with ONLY one JSON object, no prose around it:',
      '  {"commands": [{"bot": "time|finance|todo", "command": "/…"}], '
          '"reply": "short note to the user"}',
      '- "bot" is exactly "time", "finance" or "todo". Every "command" '
          'starts with / and follows that bot\'s help above exactly, '
          'including argument order. Never emit /clear.',
      '- Emit each command at most once, under exactly one bot: never '
          'repeat a command, and never send the same action to several '
          'bots. /undo undoes the last delete, edit or stop whichever '
          'bot recorded it (one shared undo), so emit it once, for '
          'that entry\'s bot — for "undo that delete" the whole plan '
          'is that single step.',
      '- Amounts are plain numbers without a currency symbol or commas '
          '(250, 12.50). Days are today, yesterday or YYYY-MM-DD; a range '
          'is YYYY-MM-DD..YYYY-MM-DD.',
      '- Never invent an id, amount or date the user did not give. For '
          '/edit, /rm, /done, /undone, /again without an id in the '
          'message, emit that bot\'s /list instead and ask which entry '
          'in "reply". When the message DOES name an id ("session 1", '
          '"task 2", "entry 2"), act on it directly — do not /list '
          'first. Likewise, only emit /list or /summary when the user '
          'asked to see entries or totals, or an id is missing: never '
          'as a preamble to a command that already has what it needs.',
      '- One @category per entry, any number of #tags. Reuse the existing '
          'label names above when the user means them.',
      '- Commands run in order, so "add X and mark it done" may need two. '
          'Keep the list to what the message actually asks for.',
      '- If the message is a question or chat and no command fits, '
          'commands is empty and "reply" answers it in one or two '
          'sentences. If it is unclear, commands is empty and "reply" '
          'asks one short clarifying question.',
      '- "reply" is optional when the commands say it all; when present '
          'it is a brief confirmation written as though the commands '
          'have already run (past tense — "Recorded…", never "I\'ll '
          'record…"), and never a made-up result.',
      if (config.extraInstruction.trim().isNotEmpty) ...[
        '',
        'The user\'s own standing instruction: '
            '${config.extraInstruction.trim()}',
      ],
    ].join('\n');
  }

  /// Reads the model's answer into a plan. The JSON object is the
  /// contract; when a model wraps it in a code fence we unwrap it, and
  /// when it answers in plain text we still rescue every line that
  /// starts with `/` (inferring the bot from the command name where the
  /// name is unambiguous) and treat the rest as the reply.
  _AiPlan _parse(String raw) {
    final steps = <_AiStep>[];
    var reply = '';

    void addStep(String? botName, String command) {
      if (steps.length >= maxCommands) return;
      final text = command.trim();
      if (!text.startsWith('/')) return;
      // One shared, one-level undo: a second /undo in the same plan
      // (models hedge by sending it to every bot) can only answer
      // "nothing to undo" after the first one already ran. The
      // prompt says so; this keeps the chat honest when it doesn't.
      if (text == '/undo' && steps.any((s) => s.command == '/undo')) {
        return;
      }
      final bot = _botNamed(botName) ?? _botForCommand(text);
      if (bot == null) return;
      steps.add((bot: bot, command: text));
    }

    final text = raw.trim();
    final unfenced = text.startsWith('```')
        ? text
              .replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '')
              .replaceFirst(RegExp(r'\s*```$'), '')
        : text;
    final start = unfenced.indexOf('{');
    final end = unfenced.lastIndexOf('}');
    final slice = start >= 0 && end > start
        ? unfenced.substring(start, end + 1)
        : unfenced;

    Object? decoded;
    try {
      decoded = jsonDecode(slice);
    } on FormatException {
      decoded = null;
    }

    if (decoded is Map) {
      final commands = decoded['commands'];
      if (commands is List) {
        for (final item in commands) {
          if (item is Map) {
            final command = item['command'] ?? item['cmd'];
            if (command is String) {
              addStep(item['bot']?.toString(), command);
            }
          } else if (item is String) {
            addStep(null, item);
          }
        }
      }
      final words = decoded['reply'] ?? decoded['message'] ?? decoded['text'];
      if (words is String) reply = words.trim();
    } else {
      // No usable JSON: rescue command lines, the rest is the reply.
      final prose = <String>[];
      for (final line in unfenced.split('\n')) {
        final trimmed = line.trim();
        if (trimmed.startsWith('/')) {
          addStep(null, trimmed);
        } else if (trimmed.isNotEmpty) {
          prose.add(trimmed);
        }
      }
      reply = prose.join('\n');
    }

    return (steps: steps, reply: reply);
  }

  BotEngine? _botNamed(String? name) => switch (name?.trim().toLowerCase()) {
    'time' || 'time_tracker' || 'timetracker' || 'timer' => _time,
    'finance' || 'finance_tracker' || 'financetracker' || 'money' => _finance,
    'todo' || 'todo_list' || 'todolist' || 'task' || 'tasks' => _todo,
    _ => null,
  };

  /// The bot a bare command belongs to, when its name is only ever one
  /// bot's. `/list`, `/edit`, `/rm` and `/undo` exist in several, so they
  /// are deliberately absent: guessing would run the wrong bot.
  BotEngine? _botForCommand(String command) {
    final name = RegExp(r'^/(\w+)')
        .firstMatch(command)
        ?.group(1)
        ?.toLowerCase();
    return switch (name) {
      'start' ||
      'stop' ||
      'status' ||
      'cancel' ||
      'again' ||
      'tag' ||
      'category' => _time,
      'income' || 'expense' || 'summary' => _finance,
      'add' || 'done' || 'undone' => _todo,
      _ => null,
    };
  }
}

/// One planned command: the bot that runs it and the command itself.
typedef _AiStep = ({BotEngine bot, String command});

/// What a model planned: the commands to run, and any words for the user.
typedef _AiPlan = ({List<_AiStep> steps, String reply});
