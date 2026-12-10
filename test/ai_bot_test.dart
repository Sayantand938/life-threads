import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_threads/life_threads.dart';
import 'package:material_ui/material_ui.dart';

/// A model that answers with a canned string (or a canned failure) and
/// remembers what it was asked — the whole agent, minus the network.
class _FakeAiClient implements AiClient {
  _FakeAiClient(this.answer, {this.failure});

  final String answer;
  final Object? failure;
  String? system;
  String? user;

  @override
  Future<String> complete({
    required String system,
    required String user,
  }) async {
    this.system = system;
    this.user = user;
    if (failure case final error?) throw error;
    return answer;
  }

  @override
  Future<List<String>> listModels() async => const ['test-model'];
}

/// A store whose AI Agent is switched on and pointed at a fake endpoint.
SessionStore _enabledStore() {
  final store = SqliteSessionStore.memory();
  const AiConfig(
    enabled: true,
    baseUrl: 'https://example.test/v1',
    apiKey: 'sk-test',
    model: 'test-model',
  ).saveTo(store.setSetting);
  return store;
}

AiAgentBot _agent(SessionStore store, _FakeAiClient fake) =>
    AiAgentBot(store, clientFor: (_) => fake);

String _plan(List<Map<String, String>> commands, [String reply = '']) =>
    jsonEncode({'commands': commands, 'reply': reply});

void main() {
  final now = DateTime(2026, 12, 10, 9, 30);
  final today = DateTime(2026, 12, 10);
  final tomorrow = DateTime(2026, 12, 11);

  group('configuration', () {
    test('defaults are off, OpenAI-shaped, and readable back', () {
      final store = SqliteSessionStore.memory();
      final fresh = AiConfig.fromSettings(store.setting);
      expect(fresh.enabled, isFalse);
      expect(fresh.baseUrl, AiConfig.defaultBaseUrl);
      expect(fresh.model, AiConfig.defaultModel);
      expect(fresh.temperature, AiConfig.defaultTemperature);
      expect(fresh.problem, contains('turned off'));

      const custom = AiConfig(
        enabled: true,
        baseUrl: 'http://localhost:11434/v1',
        model: 'llama3.1',
        temperature: 0.7,
        timeoutSeconds: 30,
        extraInstruction: 'Always tag food #food',
      );
      custom.saveTo(store.setSetting);
      final back = AiConfig.fromSettings(store.setting);
      expect(back.enabled, isTrue);
      expect(back.baseUrl, 'http://localhost:11434/v1');
      expect(back.model, 'llama3.1');
      expect(back.temperature, 0.7);
      expect(back.timeoutSeconds, 30);
      expect(back.extraInstruction, 'Always tag food #food');
      // a local endpoint needs no key
      expect(back.problem, isNull);
    });

    test('a remote endpoint without a key is told apart from a local one', () {
      expect(
        const AiConfig(
          enabled: true,
          baseUrl: 'https://api.openai.com/v1',
        ).problem,
        contains('No API key'),
      );
      expect(
        const AiConfig(
          enabled: true,
          baseUrl: 'not a url',
          apiKey: 'sk-test',
        ).problem,
        contains('not usable'),
      );
    });

    test('unreadable numbers fall back instead of breaking the agent', () {
      final store = SqliteSessionStore.memory();
      store.setSetting(AiConfig.temperatureKey, 'banana');
      store.setSetting(AiConfig.timeoutKey, '-3');
      final config = AiConfig.fromSettings(store.setting);
      expect(config.temperature, AiConfig.defaultTemperature);
      expect(config.timeoutSeconds, 5); // clamped, not negative
    });

    test('the API key never travels in a backup export', () {
      final store = _enabledStore();
      store.setSetting(SessionStore.themeKey, 'sage');
      final json = store.backup();
      expect(json, isNot(contains('sk-test')));
      expect(json, isNot(contains(AiConfig.apiKeyKey)));
      // the theme, which is device preference but not a secret, still goes
      expect(json, contains('sage'));
    });
  });

  group('translation', () {
    test('plain words become the finance bot\'s command and run', () async {
      final store = _enabledStore();
      final fake = _FakeAiClient(
        _plan([
          {'bot': 'finance', 'command': '/expense 250 coffee @food #cafe'},
        ], 'Logged your coffee.'),
      );

      final replies = await _agent(
        store,
        fake,
      ).handleAsync('I spent 250 on coffee', now: now);

      expect(fake.user, 'I spent 250 on coffee');
      expect(fake.system, contains('FINANCE TRACKER'));
      expect(fake.system, contains('/expense <amount>'));
      expect(fake.system, contains('bot: "finance"'));

      final entry = store.finance.between(today, tomorrow).single;
      expect(entry.amount, 25000);
      expect(entry.label, 'coffee');
      expect(entry.category, 'food');
      expect(entry.tags, ['cafe']);

      expect(replies.first.text, contains('AI → /expense 250 coffee'));
      expect(replies.map((r) => r.text), contains(contains('Recorded')));
      expect(replies.last.text, 'Logged your coffee.');
    });

    test('one sentence can drive several bots in order', () async {
      final store = _enabledStore();
      final fake = _FakeAiClient(
        _plan([
          {'bot': 'time', 'command': '/start homework @study'},
          {'bot': 'todo', 'command': '/add revise the notes @study'},
        ]),
      );

      await _agent(
        store,
        fake,
      ).handleAsync('Start timing homework and add revising', now: now);

      expect(store.running()?.label, 'homework');
      expect(store.todos.list().single.text, 'revise the notes');
      // the labels the plan named now exist for the prompt next time
      expect(fake.system, isNot(contains('#study')));
    });

    test('a question with no command is answered in words only', () async {
      final store = _enabledStore();
      final fake = _FakeAiClient(_plan(const [], 'You have 2 open tasks.'));

      final replies = await _agent(
        store,
        fake,
      ).handleAsync('how is my day looking?', now: now);

      expect(replies, hasLength(1));
      expect(replies.single.text, 'You have 2 open tasks.');
      expect(store.todos.list(), isEmpty);
      expect(store.running(), isNull);
    });

    test(
      'the prompt carries the label registry and the running timer',
      () async {
        final store = _enabledStore();
        final tag = store.addLabel(Taxonomy.tag, 'focus');
        final category = store.addLabel(Taxonomy.category, 'work');
        store.start('writing', now, categoryId: category.id, tagIds: [tag.id]);
        final fake = _FakeAiClient(_plan(const [], 'ok'));

        await _agent(store, fake).handleAsync('anything', now: now);

        expect(fake.system, contains('#focus'));
        expect(fake.system, contains('@work'));
        expect(fake.system, contains('Running now: "writing"'));
        expect(fake.system, contains(BotText.day(now)));
      },
    );

    test(
      'the prompt forbids preamble lists, duplicates and promises',
      () async {
        final store = _enabledStore();
        final fake = _FakeAiClient(_plan(const [], 'ok'));

        await _agent(store, fake).handleAsync('anything', now: now);

        // live-run findings: a named id needs no /list first, /undo is
        // one shared action (emit once), and the reply is shown after
        // the commands ran, so it must not promise in future tense
        expect(fake.system, contains('act on it directly'));
        expect(fake.system, contains('do not /list first'));
        expect(fake.system, contains('at most once'));
        expect(fake.system, contains('already run'));
        // and the safety rules the new ones sit beside are still there
        expect(fake.system, contains('Never invent an id'));
        expect(fake.system, contains('Never emit /clear'));
        expect(fake.system, contains('ONLY one JSON object'));
      },
    );

    test('a fenced JSON answer is unwrapped', () async {
      final store = _enabledStore();
      final fake = _FakeAiClient(
        '```json\n${_plan([
          {'bot': 'todo', 'command': '/add call mum'},
        ])}\n```',
      );

      await _agent(store, fake).handleAsync('add call mum', now: now);
      expect(store.todos.list().single.text, 'call mum');
    });

    test('plain-text answers still rescue the command lines', () async {
      final store = _enabledStore();
      final fake = _FakeAiClient('/expense 300 lunch\nDone — lunch logged.');

      final replies = await _agent(
        store,
        fake,
      ).handleAsync('300 for lunch', now: now);

      expect(store.finance.between(today, tomorrow).single.amount, 30000);
      expect(replies.last.text, 'Done — lunch logged.');
    });

    test('an ambiguous bare command is never guessed at a bot', () async {
      final store = _enabledStore();
      // "/list" belongs to all three bots: without a bot name there is no
      // honest way to run it, so the plan comes back empty-handed.
      final fake = _FakeAiClient(
        jsonEncode({
          'commands': ['/list'],
        }),
      );

      final replies = await _agent(
        store,
        fake,
      ).handleAsync('show me today', now: now);

      expect(replies.single.text, contains('gave me nothing'));
      expect(store.finance.between(today, tomorrow), isEmpty);
    });

    test('one message turns into at most ten commands', () async {
      final store = _enabledStore();
      final commands = [
        for (var i = 0; i < 15; i++)
          {'bot': 'finance', 'command': '/expense 1 item$i'},
      ];
      final fake = _FakeAiClient(_plan(commands));

      await _agent(store, fake).handleAsync('lots of little things', now: now);

      expect(store.finance.between(today, tomorrow), hasLength(10));
    });

    test('a failed call says so and changes nothing', () async {
      final store = _enabledStore();
      final fake = _FakeAiClient(
        '',
        failure: const AiException('HTTP 401: Incorrect API key'),
      );

      final replies = await _agent(
        store,
        fake,
      ).handleAsync('spent 5 on a pen', now: now);

      expect(replies.single.text, contains('AI call failed'));
      expect(replies.single.text, contains('HTTP 401'));
      expect(store.finance.between(today, tomorrow), isEmpty);
    });

    test(
      'an unexpected failure never echoes its raw error into chat',
      () async {
        final store = _enabledStore();
        // a FormatException prints its source — here standing in for a
        // request payload no error message should ever carry to the screen
        final fake = _FakeAiClient(
          '',
          failure: const FormatException('boom', 'PAYLOAD-SECRET'),
        );

        final replies = await _agent(
          store,
          fake,
        ).handleAsync('spent 5 on a pen', now: now);

        expect(replies.single.text, contains('AI call failed'));
        expect(replies.single.text, isNot(contains('PAYLOAD-SECRET')));
        expect(store.finance.between(today, tomorrow), isEmpty);
      },
    );

    test('unconfigured, the agent explains instead of calling out', () async {
      final store = SqliteSessionStore.memory(); // AI off by default
      final fake = _FakeAiClient(_plan(const []));

      final replies = await _agent(
        store,
        fake,
      ).handleAsync('spent 5 on a pen', now: now);

      expect(replies.single.text, contains('Settings → AI Agent'));
      expect(fake.system, isNull);
    });

    test('repeated /undo steps in one plan run only once', () async {
      final store = _enabledStore();
      store.finance.add(TransactionKind.expense, 1000, 'tea', now);
      FinanceBot(store).handle('/rm 1', now: now);
      expect(store.finance.find(1), isNull);

      // a hedging model sends /undo to every bot; undo is one shared
      // one-level action, so repeats can only say "nothing to undo"
      final fake = _FakeAiClient(
        _plan([
          {'bot': 'finance', 'command': '/undo'},
          {'bot': 'time', 'command': '/undo'},
          {'bot': 'todo', 'command': '/undo'},
        ]),
      );

      final replies = await _agent(
        store,
        fake,
      ).handleAsync('undo that delete', now: now);

      expect(replies.first.text, 'AI → /undo');
      expect(
        replies.map((r) => r.text),
        isNot(contains(contains('Nothing to undo'))),
      );
      expect(
        store.finance.between(today, tomorrow).any((t) => t.label == 'tea'),
        isTrue,
      );
    });

    test('/help in the AI thread answers locally, with no call', () async {
      final store = _enabledStore();
      final fake = _FakeAiClient(_plan(const []));

      final replies = _agent(store, fake).handle('/help', now: now);

      expect(replies.single.text, startsWith('AI Agent'));
      expect(replies.single.text, contains('write normally'));
      expect(fake.system, isNull);
    });
  });

  group('@ai in any thread', () {
    test('the prefix is recognised loosely and stripped exactly', () {
      expect(
        AiAgentBot.aiRequest('@ai spent 250 on coffee'),
        'spent 250 on coffee',
      );
      expect(AiAgentBot.aiRequest('@AI: hi there'), 'hi there');
      expect(AiAgentBot.aiRequest('  @ai   spaced'), 'spaced');
      expect(AiAgentBot.aiRequest('@ai'), '');
      expect(AiAgentBot.aiRequest('@aide-de-camp'), isNull);
      expect(AiAgentBot.aiRequest('write @ai later'), isNull);
      expect(AiAgentBot.aiRequest('/expense 5 pen'), isNull);
    });

    test(
      'a Todo thread answers @ai through the agent, replies and all',
      () async {
        final store = _enabledStore();
        final fake = _FakeAiClient(
          _plan([
            {'bot': 'todo', 'command': '/add water the plants @home'},
          ]),
        );
        final thread = ChatThread(
          const Bot(
            kind: BotKind.todoList,
            name: 'Todo List Bot',
            tagline: 'What is left to do',
          ),
          engine: TodoBot(store),
          aiEngine: _agent(store, fake),
        );

        await thread.sayAsync('@ai add watering the plants at home', now: now);

        expect(
          thread.messages.first.text,
          '@ai add watering the plants at home',
        );
        expect(store.todos.list().single.text, 'water the plants');
        expect(
          thread.messages.map((m) => m.text),
          contains(contains('AI → /add water the plants')),
        );
        // and the thread's own commands still work as before
        thread.say('/list', now: now);
        expect(thread.messages.last.text, contains('open'));
      },
    );

    test('plain text in a normal thread is still not a command', () {
      final store = _enabledStore();
      final thread = ChatThread(
        const Bot(
          kind: BotKind.financeTracker,
          name: 'Finance Tracker Bot',
          tagline: 'Where your money goes',
        ),
        engine: FinanceBot(store),
        aiEngine: _agent(store, _FakeAiClient(_plan(const []))),
      );

      thread.say('spent 250 on coffee', now: now);

      expect(thread.messages.last.text, contains('I only take commands'));
      expect(store.finance.between(today, tomorrow), isEmpty);
    });

    test('the AI thread itself takes plain words via its thread', () async {
      final store = _enabledStore();
      final fake = _FakeAiClient(
        _plan([
          {'bot': 'finance', 'command': '/income 5000 salary'},
        ]),
      );
      final thread = ChatThread(
        BotCatalog.bots.firstWhere((b) => b.kind == BotKind.aiAgent),
        engine: _agent(store, fake),
      );

      await thread.sayAsync('got paid 5000 salary today', now: now);

      expect(
        store.finance.between(today, tomorrow).single.kind,
        TransactionKind.income,
      );
      expect(
        thread.messages.map((m) => m.text),
        contains(contains('Recorded')),
      );
    });
  });

  group('settings screen', () {
    testWidgets('the AI fields persist as they change', (tester) async {
      final sessions = SqliteSessionStore.memory();
      await tester.pumpWidget(LifeThreadsApp(sessions: sessions));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(AppConfig.settingsTooltip));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text(AppConfig.aiSectionTitle), 200);
      expect(find.text(AppConfig.aiSectionTitle), findsOneWidget);
      expect(find.text(AppConfig.aiEnabledLabel), findsOneWidget);

      // the on/off switch sits at the top of the section
      final toggle = find.byKey(const ValueKey('aiEnabledSwitch'));
      await tester.ensureVisible(toggle);
      await tester.pumpAndSettle();
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(toggle).value, isTrue);
      expect(sessions.setting(AiConfig.enabledKey), 'true');

      // a preset fills base URL and model in one tap (the chip, not the
      // hint text above it, which also mentions Ollama)
      final ollama = find.widgetWithText(ActionChip, 'Ollama');
      await tester.ensureVisible(ollama);
      await tester.pumpAndSettle();
      await tester.tap(ollama);
      await tester.pumpAndSettle();
      expect(
        sessions.setting(AiConfig.baseUrlKey),
        'http://localhost:11434/v1',
      );
      expect(sessions.setting(AiConfig.modelKey), 'llama3.1');

      // the hosted NVIDIA NIM preset fills NVIDIA's catalog address
      // and its Nemotron model in one tap (the key is pasted in below)
      final nvidia = find.widgetWithText(ActionChip, 'NVIDIA NIM');
      await tester.ensureVisible(nvidia);
      await tester.pumpAndSettle();
      await tester.tap(nvidia);
      await tester.pumpAndSettle();
      expect(sessions.setting(AiConfig.baseUrlKey), AiConfig.nvidiaBaseUrl);
      expect(sessions.setting(AiConfig.modelKey), AiConfig.nvidiaModel);

      // the local NVIDIA NIM preset points at port 8000 and leaves the
      // model alone (it is whichever NIM image is serving)
      final nim = find.widgetWithText(ActionChip, 'NVIDIA NIM (local)');
      await tester.ensureVisible(nim);
      await tester.pumpAndSettle();
      await tester.tap(nim);
      await tester.pumpAndSettle();
      expect(sessions.setting(AiConfig.baseUrlKey), 'http://localhost:8000/v1');
      expect(sessions.setting(AiConfig.modelKey), AiConfig.nvidiaModel);

      // the key lands in the store as it is typed
      await tester.ensureVisible(find.byKey(const ValueKey('aiApiKeyField')));
      await tester.enterText(
        find.byKey(const ValueKey('aiApiKeyField')),
        'sk-secret',
      );
      await tester.pump();
      expect(sessions.setting(AiConfig.apiKeyKey), 'sk-secret');
    });
  });
}
