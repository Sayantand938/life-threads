import 'package:flutter_test/flutter_test.dart';
import 'package:life_threads/life_threads.dart';
import 'package:material_ui/material_ui.dart';

/// Drives the bot through the real composer, the way a user does.
Future<void> _say(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.tap(find.byTooltip(AppConfig.sendTooltip));
  await tester.pump();
}

void main() {
  testWidgets('the time bot answers commands in the conversation', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      LifeThreadsApp(sessions: SqliteSessionStore.memory()),
    );

    await _say(tester, '/start deep work');
    expect(find.textContaining('Started "deep work"'), findsOneWidget);

    await _say(tester, '/status');
    expect(find.textContaining('so far'), findsOneWidget);

    await _say(tester, '/list');
    // drawn as a status pill in the entry's meta row, not glued to its title
    expect(find.text('running'), findsOneWidget);

    await _say(tester, '/stop');
    expect(find.textContaining('Stopped "deep work"'), findsOneWidget);

    // the semantics of the table are covered by time_bot_test.dart; here it is
    // enough that the command reaches the bot and a reply bubble comes back
    await _say(tester, '/list');
    expect(find.textContaining('Total'), findsWidgets);
  });

  testWidgets('/clear empties the conversation, /cls does the same', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      LifeThreadsApp(sessions: SqliteSessionStore.memory()),
    );

    await _say(tester, '/start deep work');
    expect(find.textContaining('Started "deep work"'), findsOneWidget);

    await _say(tester, '/cls');
    expect(find.textContaining('Started "deep work"'), findsNothing);
    expect(find.text(AppConfig.emptyTitle), findsOneWidget);

    await _say(tester, '/start email');
    await _say(tester, '/clear');
    expect(find.textContaining('Started "email"'), findsNothing);
    expect(find.text(AppConfig.emptyTitle), findsOneWidget);
  });

  testWidgets('the finance bot does not swallow commands the composer sends', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      LifeThreadsApp(sessions: SqliteSessionStore.memory()),
    );
    await tester.tap(find.text('Finance Tracker Bot'));
    await tester.pump();

    await _say(tester, '/start anything');
    expect(find.text('/start anything'), findsOneWidget);
    expect(find.textContaining('Started'), findsNothing);
  });
}
