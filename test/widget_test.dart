import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:life_threads/life_threads.dart';

const _timeBot = 'Time Tracker Bot';
const _financeBot = 'Finance Tracker Bot';

void main() {
  late SessionStore sessions;

  setUp(() => sessions = SqliteSessionStore.memory());

  testWidgets('the sidebar lists one thread per bot', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(LifeThreadsApp(sessions: sessions));

    for (final index in [0, 1]) {
      final bot = BotCatalog.bots[index];
      expect(
        find.descendant(
          of: find.byType(ThreadSidebar),
          matching: find.text(bot.name),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('sending a message appends a bubble to the open bot', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(LifeThreadsApp(sessions: sessions));
    expect(find.text(AppConfig.emptyTitle), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'logged two hours');
    await tester.tap(find.byTooltip(AppConfig.sendTooltip));
    await tester.pump();

    expect(find.text('logged two hours'), findsOneWidget);
    expect(find.text(AppConfig.emptyTitle), findsNothing);
  });

  testWidgets('blank input is ignored', (WidgetTester tester) async {
    await tester.pumpWidget(LifeThreadsApp(sessions: sessions));

    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.byTooltip(AppConfig.sendTooltip));
    await tester.pump();

    expect(find.text(AppConfig.emptyTitle), findsOneWidget);
  });

  testWidgets('each bot keeps its own conversation', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(LifeThreadsApp(sessions: sessions));

    await tester.enterText(find.byType(TextField), 'two hours on the app');
    await tester.tap(find.byTooltip(AppConfig.sendTooltip));
    await tester.pump();

    await tester.tap(find.text(_financeBot));
    await tester.pump();

    // The finance thread starts empty; the time message is not in it.
    expect(find.text(AppConfig.emptyTitle), findsOneWidget);
    expect(find.text('two hours on the app'), findsNothing);

    await tester.enterText(find.byType(TextField), 'coffee, 4.50');
    await tester.tap(find.byTooltip(AppConfig.sendTooltip));
    await tester.pump();

    await tester.tap(find.text(_timeBot));
    await tester.pump();

    expect(find.text('two hours on the app'), findsOneWidget);
    expect(find.text('coffee, 4.50'), findsNothing);
  });

  testWidgets('a message lines up with the input box', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(LifeThreadsApp(sessions: sessions));
    await tester.enterText(find.byType(TextField), 'logged two hours');
    await tester.tap(find.byTooltip(AppConfig.sendTooltip));
    await tester.pump();

    // The box the input sits in, and the card of a message on each side.
    final box = tester.getRect(
      find.descendant(
        of: find.byType(MessageComposer),
        matching: find.byType(GlassSurface),
      ),
    );
    Rect card({required bool fromMe}) => tester.getRect(
      find
          .descendant(
            of: find.byWidgetPredicate(
              (widget) =>
                  widget is MessageBubble && widget.message.fromMe == fromMe,
            ),
            matching: find.byType(Container),
          )
          .first,
    );

    final bot = card(fromMe: false);
    final mine = card(fromMe: true);
    expect(bot.left, moreOrLessEquals(box.left));
    expect(mine.right, moreOrLessEquals(box.right));
    // The list leaves the composer its room, so no message sits behind it.
    expect(bot.bottom, lessThan(box.top));
    expect(mine.bottom, lessThan(box.top));

    // The scroll view keeps the pane's full width, so its scrollbar is on the
    // edge rather than on the composer's right margin.
    expect(
      tester
          .getSize(
            find.descendant(
              of: find.byType(ChatPanel),
              matching: find.byType(ListView),
            ),
          )
          .width,
      greaterThan(box.width),
    );
  });

  testWidgets('a phone keeps the bots in a drawer', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(LifeThreadsApp(sessions: sessions));
    final finance = find.descendant(
      of: find.byType(ThreadSidebar),
      matching: find.text(_financeBot),
    );
    expect(find.byType(TextField), findsOneWidget);
    expect(
      finance.hitTestable(),
      findsNothing,
      reason: 'off-screen by default',
    );

    // The menu brings the list over the conversation.
    await tester.tap(find.byTooltip(AppConfig.botsLabel));
    await tester.pumpAndSettle();
    expect(finance.hitTestable(), findsOneWidget);

    // Picking a bot switches the thread and puts the list away again.
    await tester.tap(finance);
    await tester.pumpAndSettle();
    expect(finance.hitTestable(), findsNothing);
    expect(find.text(BotCatalog.emptyHint(BotCatalog.bots[1])), findsOneWidget);

    // Narrow gutters: the box gets the width, the chrome stays out of its way.
    final box = tester.getRect(
      find.descendant(
        of: find.byType(MessageComposer),
        matching: find.byType(GlassSurface),
      ),
    );
    expect(box.width, moreOrLessEquals(390 - 2 * AppConfig.narrowInset));
    final pill = tester.getRect(
      find
          .ancestor(
            of: find.descendant(
              of: find.byType(ChatPanel),
              matching: find.text(_financeBot),
            ),
            matching: find.byType(GlassSurface),
          )
          .first,
    );
    expect(
      pill.right,
      lessThanOrEqualTo(
        tester.getRect(find.byTooltip(AppConfig.settingsTooltip)).left,
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a store that will not open says so instead of nothing', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const StoreFailedApp(error: 'disk is full'));

    expect(find.text(AppConfig.storeErrorTitle), findsOneWidget);
    expect(find.text(AppConfig.storeErrorHint), findsOneWidget);
    expect(find.text('disk is full'), findsOneWidget);
  });

  testWidgets('a reply list is stacked cards on the day', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: Scaffold(
          body: MessageBubble(
            message: ChatMessage(
              '2026-12-06',
              fromMe: false,
              list: const ReplyList(
                [
                  ReplyCard(
                    'a task name long enough that it has to wrap inside the card '
                    'rather than pushing it wide',
                    figure: '0:46',
                    meta: ['#7', '13:14-14:00'],
                    category: 'work',
                    tags: ['focus'],
                  ),
                ],
                bot: 'time_tracker',
                footer: ReplyCard('Total', figure: '0:46'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // no overflow, and the total still renders in its band
    expect(tester.takeException(), isNull);
    expect(find.text('0:46'), findsNWidgets(2)); // the entry and the total
    expect(find.text('Total'), findsOneWidget);

    // the id and the clock range are one muted meta line; the labels are
    // pills of their own
    expect(find.text('#7 · 13:14-14:00'), findsOneWidget);
    expect(find.text('@work'), findsOneWidget);
    expect(find.text('#focus'), findsOneWidget);

    // a long title wraps instead of widening the card, and is never cut
    final title = tester.widget<Text>(
      find.textContaining('a task name long enough'),
    );
    expect(title.maxLines, isNull);
    expect(title.overflow, isNull);
    final titleBox = tester.getSize(
      find.textContaining('a task name long enough'),
    );
    expect(titleBox.height, greaterThan(24));
    expect(
      titleBox.width,
      lessThanOrEqualTo(tester.getSize(find.byType(MessageBubble)).width),
    );
  });

  testWidgets('a phone shows the same cards, nothing off-screen', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: Scaffold(
          body: MessageBubble(
            message: ChatMessage(
              '2026-12-06',
              fromMe: false,
              list: const ReplyList(
                [
                  ReplyCard(
                    'write the settings screen',
                    figure: '1:30',
                    meta: ['09:00-10:30'],
                    category: 'work',
                    tags: ['focus'],
                  ),
                ],
                bot: 'time_tracker',
                footer: ReplyCard('Total', figure: '1:30'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    // nothing is cut off and nothing needs a sideways swipe
    expect(find.byType(Table), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ReplyListView),
        matching: find.byType(Scrollable),
      ),
      findsNothing,
    );
    expect(
      tester.getSize(find.byType(ReplyListView)).width,
      lessThan(360),
      reason: 'the list must fit the phone, not the other way round',
    );
    expect(find.text('09:00-10:30'), findsOneWidget);
    expect(find.text('@work'), findsOneWidget);
    expect(find.text('#focus'), findsOneWidget);
  });

  testWidgets('a desktop window shows the same cards', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: Scaffold(
          body: MessageBubble(
            message: ChatMessage(
              '2026-12-06',
              fromMe: false,
              list: const ReplyList(
                [
                  ReplyCard(
                    'write the settings screen',
                    figure: '1:30',
                    meta: ['09:00-10:30'],
                    category: 'work',
                    tags: ['focus'],
                  ),
                ],
                bot: 'time_tracker',
                footer: ReplyCard('Total', figure: '1:30'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // one layout everywhere: no grid, no columns to fall out of alignment
    expect(tester.takeException(), isNull);
    expect(find.byType(Table), findsNothing);
    expect(find.text('write the settings screen'), findsOneWidget);
    expect(find.text('09:00-10:30'), findsOneWidget);
  });

  testWidgets('the list header copies the day as JSON', (
    WidgetTester tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: Scaffold(
          body: MessageBubble(
            message: ChatMessage(
              '2026-12-06',
              fromMe: false,
              list: const ReplyList(
                [ReplyCard('write the settings screen', figure: '1:30')],
                bot: 'time_tracker',
                date: '2026-12-06',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byTooltip(AppConfig.copyTooltip));
    await tester.pump();

    final payload = jsonDecode(copied!) as Map<String, Object?>;
    expect(payload['bot'], 'time_tracker');
    expect(payload['date'], '2026-12-06');
    expect(
      (payload['entries']! as List).single,
      containsPair('title', 'write the settings screen'),
    );

    // the tap is not silent: the icon turns into a check, then back
    expect(find.byTooltip(AppConfig.copiedTooltip), findsOneWidget);
    await tester.pump(AppConfig.copyFeedback);
    expect(find.byTooltip(AppConfig.copyTooltip), findsOneWidget);
  });
}
