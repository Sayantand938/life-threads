import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:life_threads/life_threads.dart';
import 'package:life_threads/main.dart';

const _timeBot = 'Time Tracker Bot';
const _financeBot = 'Finance Tracker Bot';

void main() {
  testWidgets('the sidebar lists one thread per bot', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const LifeThreadsApp());

    for (final index in [0, 1]) {
      final bot = AppConfig.bots[index];
      expect(find.widgetWithText(ListTile, bot.name), findsOneWidget);
    }
  });

  testWidgets('sending a message appends a bubble to the open bot', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const LifeThreadsApp());
    expect(find.text(AppConfig.emptyTitle), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'logged two hours');
    await tester.tap(find.byTooltip(AppConfig.sendTooltip));
    await tester.pump();

    expect(find.text('logged two hours'), findsOneWidget);
    expect(find.text(AppConfig.emptyTitle), findsNothing);
  });

  testWidgets('blank input is ignored', (WidgetTester tester) async {
    await tester.pumpWidget(const LifeThreadsApp());

    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.byTooltip(AppConfig.sendTooltip));
    await tester.pump();

    expect(find.text(AppConfig.emptyTitle), findsOneWidget);
  });

  testWidgets('each bot keeps its own conversation', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const LifeThreadsApp());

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
}
