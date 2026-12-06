import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:life_threads/life_threads.dart';
import 'package:life_threads/main.dart';

const _timeBot = 'Time Tracker Bot';
const _financeBot = 'Finance Tracker Bot';

void main() {
  late SessionStore sessions;

  setUp(() => sessions = SessionStore.memory());

  testWidgets('the sidebar lists one thread per bot', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(LifeThreadsApp(sessions: sessions));

    for (final index in [0, 1]) {
      final bot = AppConfig.bots[index];
      expect(find.widgetWithText(ListTile, bot.name), findsOneWidget);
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

    await tester.tap(find.widgetWithText(ListTile, _financeBot));
    await tester.pump();

    // The finance thread starts empty; the time message is not in it.
    expect(find.text(AppConfig.emptyTitle), findsOneWidget);
    expect(find.text('two hours on the app'), findsNothing);

    await tester.enterText(find.byType(TextField), 'coffee, 4.50');
    await tester.tap(find.byTooltip(AppConfig.sendTooltip));
    await tester.pump();

    await tester.tap(find.widgetWithText(ListTile, _timeBot));
    await tester.pump();

    expect(find.text('two hours on the app'), findsOneWidget);
    expect(find.text('coffee, 4.50'), findsNothing);
  });

  testWidgets('a store that will not open says so instead of nothing', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const StoreFailedApp(error: 'disk is full'));

    expect(find.text(AppConfig.storeErrorTitle), findsOneWidget);
    expect(find.text(AppConfig.storeErrorHint), findsOneWidget);
    expect(find.text('disk is full'), findsOneWidget);
  });

  testWidgets('a reply list is two-line cards', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: Scaffold(
          body: MessageBubble(
            message: ChatMessage(
              '2026-12-06',
              fromMe: false,
              list: const ReplyList([
                ReplyCard(
                  'a task name long enough that it has to wrap inside the card '
                  'rather than pushing it wide',
                  figure: '0:46',
                  meta: ['13:14-14:00', '@work', '#focus'],
                ),
              ], footer: ReplyCard('Total', figure: '0:46')),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // no overflow, and the total still renders under its rule
    expect(tester.takeException(), isNull);
    expect(find.text('0:46'), findsNWidgets(2)); // the entry and the total
    expect(find.text('Total'), findsOneWidget);

    // the details sit on a muted second line, so no column is pushed off
    expect(find.text('13:14-14:00 · @work · #focus'), findsOneWidget);

    // a long title wraps instead of widening the card
    final title = tester.getSize(
      find.textContaining('a task name long enough'),
    );
    expect(title.height, greaterThan(24));
    expect(
      title.width,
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
              list: const ReplyList([
                ReplyCard(
                  'write the settings screen',
                  figure: '1:30',
                  meta: ['09:00-10:30', '@work', '#focus'],
                ),
              ], footer: ReplyCard('Total', figure: '1:30')),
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
    expect(find.text('09:00-10:30 · @work · #focus'), findsOneWidget);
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
              list: const ReplyList([
                ReplyCard(
                  'write the settings screen',
                  figure: '1:30',
                  meta: ['09:00-10:30', '@work', '#focus'],
                ),
              ], footer: ReplyCard('Total', figure: '1:30')),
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
    expect(find.text('09:00-10:30 · @work · #focus'), findsOneWidget);
  });
}
