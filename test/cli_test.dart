import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_threads/life_threads.dart';
import 'package:path/path.dart' as p;

import '../bin/life_threads.dart' as cli;

/// A model that plans one canned expense (or just replies) — the CLI's
/// AI mode, minus the network.
class _FakeAiClient implements AiClient {
  @override
  Future<String> complete({
    required String system,
    required String user,
  }) async => user.toLowerCase().contains('spent')
      ? '{"commands":[{"bot":"finance","command":"/expense 42 fake"}],'
            '"reply":"recorded it"}'
      : '{"commands":[],"reply":"fake reply"}';

  @override
  Future<List<String>> listModels() async => const [];
}

void main() {
  late Directory dir;
  late String dbPath;
  final out = <String>[];

  setUp(() {
    dir = Directory.systemTemp.createTempSync('lt_cli_');
    dbPath = p.join(dir.path, 'sessions.db');
    out.clear();
  });

  tearDown(() => dir.deleteSync(recursive: true));

  Future<int> run(
    List<String> args, {
    Stream<String>? input,
    bool fakeAi = true,
  }) => cli.cliMain(
    args,
    input: input,
    emit: out.add,
    clientFor: fakeAi ? (_) => _FakeAiClient() : null,
  );

  void seedAiConfig() {
    final store = SqliteSessionStore.file(dbPath);
    const AiConfig(
      enabled: true,
      baseUrl: AiConfig.nvidiaBaseUrl,
      apiKey: 'nvapi-test',
      model: AiConfig.nvidiaModel,
    ).saveTo(store.setSetting);
    store.close();
  }

  List<Transaction> expenses() {
    final store = SqliteSessionStore.file(dbPath);
    addTearDown(store.close);
    return store.finance
        .between(DateTime(2000), DateTime(2100))
        .where((t) => t.kind == TransactionKind.expense)
        .toList();
  }

  test('--help prints usage; an unknown option is exit 2', () async {
    expect(await run(['--help']), 0);
    expect(out.join('\n'), contains('headless CLI'));
    expect(out.join('\n'), contains('--bot'));

    out.clear();
    expect(await run(['--bogus']), 2);
    expect(out.join('\n'), contains('Unknown option'));
  });

  test('the default database path is the GUI folder, XDG first', () {
    if (!Platform.isLinux) return;
    expect(
      cli.defaultDbPath({'HOME': '/home/x', 'XDG_DATA_HOME': '/xdg'}),
      '/xdg/com.sayantan.life_threads/sessions.db',
    );
    expect(
      cli.defaultDbPath({'HOME': '/home/x'}),
      '/home/x/.local/share/com.sayantan.life_threads/sessions.db',
    );
  });

  test('one-shot slash command runs its bot and persists', () async {
    final code = await run([
      '--bot',
      'finance',
      '--db',
      dbPath,
      '/expense',
      '12.50',
      'coffee',
    ]);

    expect(code, 0);
    expect(out.join('\n'), contains('Recorded ₹12.50'));
    expect(expenses().single.label, 'coffee');
    expect(expenses().single.amount, 1250);
  });

  test('the stdin loop runs lines until exit, then stops', () async {
    final code = await run(
      ['--bot', 'todo', '--db', dbPath],
      input: Stream.fromIterable([
        '/add buy milk',
        '/list open',
        'exit',
        '/add never happens',
      ]),
    );

    expect(code, 0);
    final text = out.join('\n');
    expect(text, contains('Added #1 "buy milk"'));
    expect(text, contains('buy milk'));

    final store = SqliteSessionStore.file(dbPath);
    addTearDown(store.close);
    expect(store.todos.list(), hasLength(1));
  });

  test('plain words in ai mode run through the configured agent', () async {
    seedAiConfig();

    final code = await run(['--db', dbPath, 'I spent 42 on fake']);

    expect(code, 0);
    expect(out.join('\n'), contains('AI → /expense 42 fake'));
    expect(expenses().single.label, 'fake');
  });

  test('@ai routes from a bot thread, as in the GUI', () async {
    seedAiConfig();

    final code = await run([
      '--bot',
      'finance',
      '--db',
      dbPath,
      '@ai I spent 42 on fake',
    ]);

    expect(code, 0);
    expect(out.join('\n'), contains('AI → /expense 42 fake'));
    expect(expenses().single.label, 'fake');
  });

  test('ai mode without setup explains itself instead of failing', () async {
    final code = await run(['--db', dbPath, 'stop the timer']);

    expect(code, 0);
    expect(out.join('\n'), contains('turned off'));
  });

  test('--settings shows the saved config with the key masked', () async {
    seedAiConfig();

    expect(await run(['--db', dbPath, '--settings']), 0);
    final text = out.join('\n');
    expect(text, contains('enabled: true'));
    expect(text, contains(AiConfig.nvidiaBaseUrl));
    expect(text, contains(AiConfig.nvidiaModel));
    expect(text, contains('apiKey: set (10 chars)'));
    expect(text, isNot(contains('nvapi-test')));
  });

  test('--set persists through the store and prints masked settings', () async {
    final code = await run([
      '--db',
      dbPath,
      '--set',
      'enabled=true',
      '--set',
      'base-url=${AiConfig.nvidiaBaseUrl}',
      '--set',
      'model=${AiConfig.nvidiaModel}',
      '--set',
      'api-key=sekrit',
      '--set',
      'temperature=0.7',
    ]);

    expect(code, 0);
    expect(out.join('\n'), isNot(contains('sekrit')));

    final store = SqliteSessionStore.file(dbPath);
    addTearDown(store.close);
    final config = AiConfig.fromSettings(store.setting);
    expect(config.enabled, isTrue);
    expect(config.baseUrl, AiConfig.nvidiaBaseUrl);
    expect(config.model, AiConfig.nvidiaModel);
    expect(config.apiKey, 'sekrit');
    expect(config.temperature, 0.7);
    expect(config.isUsable, isTrue);
  });

  test('a bad --set pair is exit 2 and saves nothing', () async {
    expect(await run(['--db', dbPath, '--set', 'bogus=1']), 2);
    expect(await run(['--db', dbPath, '--set', 'temperature=hot']), 2);
    expect(await run(['--db', dbPath, '--set', 'novalue']), 2);

    final store = SqliteSessionStore.file(dbPath);
    addTearDown(store.close);
    expect(AiConfig.fromSettings(store.setting).enabled, isFalse);
  });

  test('backup export excludes the key; import restores the rows', () async {
    seedAiConfig();
    await run([
      '--bot',
      'finance',
      '--db',
      dbPath,
      '/expense',
      '12.50',
      'coffee',
    ]);
    out.clear();

    final file = File(p.join(dir.path, 'backup.json'));
    expect(await run(['--db', dbPath, '--backup-export', file.path]), 0);
    final saved = file.readAsStringSync();
    expect(saved, contains('coffee'));
    expect(saved, isNot(contains('nvapi-test')));

    final other = p.join(dir.path, 'other.db');
    out.clear();
    expect(await run(['--db', other, '--backup-import', file.path]), 0);
    expect(out.join('\n'), contains('Imported'));

    final restored = SqliteSessionStore.file(other);
    addTearDown(restored.close);
    expect(
      restored.finance.between(DateTime(2000), DateTime(2100)).single.label,
      'coffee',
    );
  });

  test('backup export to stdout; a garbage import changes nothing', () async {
    await run(['--bot', 'finance', '--db', dbPath, '/expense', '3', 'tea']);
    out.clear();

    expect(await run(['--db', dbPath, '--backup-export', '-']), 0);
    expect(out.join('\n'), contains('tea'));

    final bad = File(p.join(dir.path, 'bad.json'))
      ..writeAsStringSync('not a backup');
    out.clear();
    expect(await run(['--db', dbPath, '--backup-import', bad.path]), 1);
    expect(out.join('\n'), contains('nothing changed'));
    expect(expenses().single.label, 'tea');
  });
}
