import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'package:life_threads/application/data/openai_compatible_client.dart';
import 'package:life_threads/application/data/sqlite_session_store.dart';
import 'package:life_threads/domain/bots/bot_catalog.dart';
import 'package:life_threads/domain/bots/bot_registry.dart';
import 'package:life_threads/domain/conversation/chat_thread.dart';
import 'package:life_threads/domain/entities/ai_config.dart';
import 'package:life_threads/domain/entities/bot.dart';
import 'package:life_threads/domain/entities/chat_message.dart';
import 'package:life_threads/domain/services/ai_client.dart';

/// Life Threads, headless: the same bots, the same database and the
/// same AI Agent as the GUI, driven from a terminal — one message per
/// invocation, or an interactive line loop when no message is given.
///
/// Run from the repo root, no window needed:
///
///     dart run bin/life_threads.dart "stop the timer"
///     dart run bin/life_threads.dart --bot finance /list today
///     printf '/expense 12.50 coffee\n/list\n' | \
///       dart run bin/life_threads.dart --bot finance

/// The app id path_provider builds the GUI's support directory from
/// on Linux (`linux/CMakeLists.txt` APPLICATION_ID) — the CLI computes
/// the same folder from the environment, so both modes open the very
/// same `sessions.db`.
const _appId = 'com.sayantan.life_threads';

const _bots = <String, BotKind>{
  'ai': BotKind.aiAgent,
  'time': BotKind.timeTracker,
  'time-tracker': BotKind.timeTracker,
  'finance': BotKind.financeTracker,
  'finance-tracker': BotKind.financeTracker,
  'todo': BotKind.todoList,
  'todo-list': BotKind.todoList,
};

const usage = '''
Life Threads — headless CLI (same bots and database as the GUI)

Usage:
  life_threads [--bot ai|time|finance|todo] [--db PATH] [message...]
  life_threads [--bot ...] [--db PATH]          (interactive loop)

  --bot   which thread to speak in (default: ai)
          ai      plain words, translated by the AI Agent
                    (needs Settings -> AI Agent enabled in the app,
                    or NVIDIA_API_KEY in the environment — see below)
          time|finance|todo
                    slash commands for that bot, e.g. /start, /expense,
                    /add; prefix a message with @ai to have the AI
                    Agent translate it instead
  --db    database file (default: the GUI's own sessions.db;
          the LIFE_THREADS_DB environment variable also works)
  --settings
          print the AI Agent settings as saved (the API key is
          shown only as set/unset, never its value)
  --set key=value
          set one AI Agent setting (repeatable): enabled=true|false,
          base-url, model, api-key, temperature, timeout,
          extra-instruction. Prints the settings afterwards.
  --backup-export PATH
          write the whole-database backup JSON to PATH (the ai_*
          settings, key included, are never exported); - is stdout
  --backup-import PATH
          replace everything with the backup at PATH; - is stdin.
          Prints how many rows were imported.

With no message, lines are read from stdin until EOF or `exit`.
`/clear` and `/cls` empty the (in-memory) conversation, as in the GUI.

Environment:
  LIFE_THREADS_DB   database path when --db is not given
  NVIDIA_API_KEY    overrides the API key saved in Settings, so the
                    AI Agent can run in scripts and CI with no GUI
                    setup. Never printed.

Examples:
  life_threads "I spent 250 on coffee #food"
  life_threads --bot finance /summary month
  life_threads --bot time /status
  life_threads --set enabled=true --set api-key=nvapi-...
  life_threads --backup-export ~/Documents/backup.json
''';

/// Where the GUI keeps `sessions.db`, worked out without Flutter:
/// XDG on Linux, Library/Application Support on macOS, AppData on
/// Windows — each under [_appId], matching path_provider.
String defaultDbPath([Map<String, String>? env]) {
  final e = env ?? Platform.environment;
  final home = e['HOME'] ?? e['USERPROFILE'] ?? '.';
  final path = switch (Platform.operatingSystem) {
    'macos' => p.join(
      home,
      'Library',
      'Application Support',
      _appId,
      'sessions.db',
    ),
    'windows' => p.join(
      e['APPDATA'] ?? p.join(home, 'AppData', 'Roaming'),
      _appId,
      'sessions.db',
    ),
    _ => p.join(
      e['XDG_DATA_HOME'] ?? p.join(home, '.local', 'share'),
      _appId,
      'sessions.db',
    ),
  };
  return path;
}

/// One reply as terminal lines: its text, then any list cards and the
/// list's footer — the same figures the GUI draws, in plain text.
String renderMessage(ChatMessage message) {
  final lines = <String>[message.text];
  final list = message.list;
  if (list != null) {
    for (final card in list.cards) {
      lines.add('- ${_cardText(card.title, card.figure, card.meta)}');
    }
    final footer = list.footer;
    if (footer != null) {
      lines.add(_cardText(footer.title, footer.figure, footer.meta));
    }
  }
  return lines.join('\n');
}

String _cardText(String title, String? figure, List<String> meta) => [
  title,
  if (figure != null && figure.isNotEmpty) figure,
  if (meta.isNotEmpty) meta.join(' · '),
].join(' — ');

/// The saved AI Agent settings as text. The key is reported only as
/// set (with its length) or unset — a settings dump gets pasted into
/// bug reports, and the key must never travel in it.
String describeSettings(AiConfig config) => [
  'AI Agent settings:',
  '  enabled: ${config.enabled}',
  '  baseUrl: ${config.baseUrl}',
  '  model: ${config.model}',
  '  apiKey: ${config.apiKey.isEmpty ? 'not set' : 'set (${config.apiKey.length} chars)'}',
  '  temperature: ${config.temperature}',
  '  timeoutSeconds: ${config.timeoutSeconds}',
  '  extraInstruction: ${config.extraInstruction.isEmpty ? '(none)' : config.extraInstruction}',
].join('\n');

/// [config] with every `--set` pair applied — or a [FormatException]
/// naming the pair that did not parse, before anything is saved.
/// Temperature and timeout clamp the way the Settings screen's
/// slider and field do.
AiConfig applySets(AiConfig config, Map<String, String> sets) {
  var enabled = config.enabled;
  var baseUrl = config.baseUrl;
  var model = config.model;
  var apiKey = config.apiKey;
  var temperature = config.temperature;
  var timeout = config.timeoutSeconds;
  var extra = config.extraInstruction;

  for (final entry in sets.entries) {
    final value = entry.value;
    switch (entry.key) {
      case 'enabled':
        final v = value.trim().toLowerCase();
        if (v != 'true' && v != 'false') {
          throw FormatException(
            '--set enabled needs true or false (got "$value")',
          );
        }
        enabled = v == 'true';
      case 'base-url' || 'baseUrl' || 'base_url':
        baseUrl = value;
      case 'model':
        model = value;
      case 'api-key' || 'apiKey' || 'api_key':
        apiKey = value;
      case 'temperature':
        final parsed = double.tryParse(value.trim());
        if (parsed == null) {
          throw FormatException(
            '--set temperature needs a number (got "$value")',
          );
        }
        temperature = parsed.clamp(0, 2).toDouble();
      case 'timeout' || 'timeoutSeconds':
        final parsed = int.tryParse(value.trim());
        if (parsed == null) {
          throw FormatException(
            '--set timeout needs whole seconds (got "$value")',
          );
        }
        timeout = parsed.clamp(5, 300);
      case 'extra-instruction' || 'extraInstruction':
        extra = value;
      default:
        throw FormatException(
          'Unknown setting "${entry.key}". Use enabled, base-url, '
          'model, api-key, temperature, timeout or extra-instruction.',
        );
    }
  }

  return config.copyWith(
    enabled: enabled,
    baseUrl: baseUrl,
    model: model,
    apiKey: apiKey,
    temperature: temperature,
    timeoutSeconds: timeout,
    extraInstruction: extra,
  );
}

/// The CLI's one pass. [input] replaces stdin in tests (already
/// line-split), [emit] replaces stdout, and [clientFor] replaces the
/// real HTTP client — the seams the widget-free tests drive.
Future<int> cliMain(
  List<String> args, {
  Stream<String>? input,
  void Function(String message)? emit,
  AiClient Function(AiConfig config)? clientFor,
}) async {
  final out = emit ?? (message) => stdout.writeln(message);

  var kind = BotKind.aiAgent;
  String? dbPath;
  var showSettings = false;
  String? backupExport;
  String? backupImport;
  final sets = <String, String>{};
  final words = <String>[];

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    String value() {
      final eq = arg.indexOf('=');
      if (eq >= 0) return arg.substring(eq + 1);
      if (i + 1 >= args.length) {
        throw FormatException('missing value for $arg');
      }
      return args[++i];
    }

    try {
      if (arg == '-h' || arg == '--help') {
        out(usage.trimRight());
        return 0;
      } else if (arg == '--bot' || arg.startsWith('--bot=')) {
        final name = value().toLowerCase();
        final found = _bots[name];
        if (found == null) {
          out('Unknown bot "$name". Use ai, time, finance or todo.\n');
          out(usage.trimRight());
          return 2;
        }
        kind = found;
      } else if (arg == '--db' || arg.startsWith('--db=')) {
        dbPath = value();
      } else if (arg == '--settings') {
        showSettings = true;
      } else if (arg == '--set' || arg.startsWith('--set=')) {
        final pair = value();
        final eq = pair.indexOf('=');
        if (eq <= 0) {
          throw FormatException(
            '--set needs key=value (got "$pair"). '
            'Keys: enabled, base-url, model, api-key, temperature, '
            'timeout, extra-instruction.',
          );
        }
        sets[pair.substring(0, eq).trim()] = pair.substring(eq + 1);
      } else if (arg == '--backup-export' ||
          arg.startsWith('--backup-export=')) {
        backupExport = value();
      } else if (arg == '--backup-import' ||
          arg.startsWith('--backup-import=')) {
        backupImport = value();
      } else if (arg == '--') {
        words.addAll(args.sublist(i + 1));
        break;
      } else if (arg.startsWith('-')) {
        out('Unknown option "$arg".\n');
        out(usage.trimRight());
        return 2;
      } else {
        words.add(arg);
      }
    } on FormatException catch (error) {
      out('${error.message}\n');
      out(usage.trimRight());
      return 2;
    }
  }

  final String path;
  if (dbPath != null) {
    path = dbPath;
  } else {
    final fromEnv = Platform.environment['LIFE_THREADS_DB']?.trim();
    path = (fromEnv != null && fromEnv.isNotEmpty) ? fromEnv : defaultDbPath();
  }

  final SqliteSessionStore store;
  try {
    store = SqliteSessionStore.file(path);
  } catch (error) {
    out('Could not open the database at $path: $error');
    return 1;
  }

  try {
    // Settings show/set and backup export/import: whole-store
    // operations, no conversation. They never mix with a message,
    // with each other, or (for import) with the REPL's stdin.
    final admin =
        showSettings ||
        sets.isNotEmpty ||
        backupExport != null ||
        backupImport != null;
    if (admin) {
      final modes = [
        if (showSettings || sets.isNotEmpty) 'settings',
        if (backupExport != null) 'backup-export',
        if (backupImport != null) 'backup-import',
      ];
      if (words.isNotEmpty || modes.length > 1) {
        out(
          'Settings and backup options cannot be combined with a '
          'message or each other.\n',
        );
        out(usage.trimRight());
        return 2;
      }

      if (backupExport != null) {
        final json = store.backup();
        try {
          if (backupExport == '-') {
            out(json);
          } else {
            final file = File(backupExport);
            file.parent.createSync(recursive: true);
            file.writeAsStringSync(json);
            out('Backup saved to $backupExport');
          }
          return 0;
        } catch (error) {
          out('Could not write the backup to $backupExport: $error');
          return 1;
        }
      }

      if (backupImport != null) {
        try {
          final text = backupImport == '-'
              ? await (input ?? stdin.transform(utf8.decoder)).join()
              : File(backupImport).readAsStringSync();
          final counts = store.restore(text);
          final rows = counts.values.fold<int>(0, (sum, n) => sum + n);
          out('Imported $rows rows.');
          return 0;
        } on FormatException catch (error) {
          out('Import failed, nothing changed: ${error.message}');
          return 1;
        } catch (error) {
          out('Import failed, nothing changed: $error');
          return 1;
        }
      }

      var config = AiConfig.fromSettings(store.setting);
      if (sets.isNotEmpty) {
        try {
          config = applySets(config, sets);
        } on FormatException catch (error) {
          out('${error.message}\n');
          return 2;
        }
        config.saveTo(store.setSetting);
      }
      out(describeSettings(config));
      return 0;
    }

    // The settings (endpoint, model, key) are the GUI's own, read
    // from the shared database; NVIDIA_API_KEY, when set, overrides
    // the saved key so scripts need no Settings visit first.
    AiClient buildClient(AiConfig config) {
      final key = Platform.environment['NVIDIA_API_KEY']?.trim();
      final effective = (clientFor == null && key != null && key.isNotEmpty)
          ? config.copyWith(apiKey: key)
          : config;
      return (clientFor ?? (c) => OpenAiCompatibleClient(c))(effective);
    }

    final bot = BotCatalog.bots.firstWhere((b) => b.kind == kind);
    final thread = ChatThread(
      bot,
      engine: engineFor(kind, store, aiClient: buildClient),
      aiEngine: kind == BotKind.aiAgent
          ? null
          : engineFor(BotKind.aiAgent, store, aiClient: buildClient),
    );

    Future<void> send(String line) async {
      final before = thread.messages.length;
      await thread.sayAsync(line, now: DateTime.now());
      for (final message in thread.messages.skip(before)) {
        if (!message.fromMe) out(renderMessage(message));
      }
    }

    if (words.isNotEmpty) {
      await send(words.join(' '));
      return 0;
    }

    // Interactive loop: a prompt only on a real terminal, so piped
    // input stays clean enough to script against.
    final interactive = input == null && stdin.hasTerminal;
    final lines =
        input ?? stdin.transform(utf8.decoder).transform(const LineSplitter());
    final iterator = StreamIterator<String>(lines);
    while (true) {
      if (interactive) stdout.write('> ');
      if (!await iterator.moveNext()) break;
      final line = iterator.current.trim();
      if (line.isEmpty) continue;
      if (line == 'exit' || line == 'quit') break;
      await send(line);
    }
    return 0;
  } finally {
    store.close();
  }
}

Future<void> main(List<String> args) async {
  exitCode = await cliMain(args);
}
