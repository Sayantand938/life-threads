import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_threads/life_threads.dart';
import 'package:life_threads/main.dart';
import 'package:material_ui/material_ui.dart';

/// The composer's focus node, after pumping a fresh app.
Future<FocusNode> pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(LifeThreadsApp(sessions: SessionStore.memory()));
  await tester.pump();
  return tester.widget<MessageComposer>(find.byType(MessageComposer)).focusNode;
}

TextEditingController composer(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller!;

String composerText(WidgetTester tester) => composer(tester).text;

void main() {
  testWidgets('/ puts the caret in the composer and opens the command', (
    WidgetTester tester,
  ) async {
    final composerFocus = await pumpApp(tester);
    expect(composerFocus.hasFocus, isFalse);

    await tester.sendKeyEvent(LogicalKeyboardKey.slash);
    await tester.pump();

    expect(composerFocus.hasFocus, isTrue);
    expect(composerText(tester), '/');
    // ready to be typed over, not stuck before the slash
    expect(
      composer(tester).selection,
      const TextSelection.collapsed(offset: 1),
    );
  });

  testWidgets('/ works even when nothing at all holds focus', (
    WidgetTester tester,
  ) async {
    final composerFocus = await pumpApp(tester);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    expect(composerFocus.hasFocus, isFalse);

    await tester.sendKeyEvent(LogicalKeyboardKey.slash);
    await tester.pump();

    expect(composerFocus.hasFocus, isTrue);
    expect(composerText(tester), '/');
  });

  testWidgets('/ while typing goes into the field, not the shortcut', (
    WidgetTester tester,
  ) async {
    final composerFocus = await pumpApp(tester);
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'deep work');
    expect(composerFocus.hasFocus, isTrue);

    // the shortcut stands down, so the draft is untouched
    await tester.sendKeyEvent(LogicalKeyboardKey.slash);
    await tester.pump();
    expect(composerText(tester), 'deep work');
  });

  testWidgets('a second / does not stack up', (WidgetTester tester) async {
    await pumpApp(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.slash);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.slash);
    await tester.pump();

    expect(composerText(tester), '/');
  });

  testWidgets('/ on the settings screen stays out of the chat', (
    WidgetTester tester,
  ) async {
    final composerFocus = await pumpApp(tester);
    await tester.tap(find.byTooltip(AppConfig.settingsTooltip));
    await tester.pumpAndSettle();
    expect(find.text(AppConfig.settingsTitle), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.slash);
    await tester.pump();

    // the composer behind the pushed route is neither focused nor written to
    expect(composerFocus.hasFocus, isFalse);
    expect(
      tester
          .widget<TextField>(find.byType(TextField, skipOffstage: false))
          .controller
          ?.text,
      isEmpty,
    );
  });

  testWidgets('/ lists the commands and narrows as you type', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    expect(find.byType(CommandPalette), findsNothing);

    await tester.enterText(find.byType(TextField), '/');
    await tester.pump();
    expect(find.byType(CommandPalette), findsOneWidget);
    expect(find.text('/start <label> [#tag] [@category]'), findsOneWidget);
    expect(find.text('/help'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '/st');
    await tester.pump();
    expect(find.text('/start <label> [#tag] [@category]'), findsOneWidget);
    expect(find.text('/status'), findsOneWidget);
    expect(find.textContaining('/category'), findsNothing);

    // a finished command name needs no more suggestions
    await tester.enterText(find.byType(TextField), '/status');
    await tester.pump();
    expect(find.byType(CommandPalette), findsNothing);

    // nor does plain text
    await tester.enterText(find.byType(TextField), 'deep work');
    await tester.pump();
    expect(find.byType(CommandPalette), findsNothing);
  });

  testWidgets('picking a suggestion completes the command', (
    WidgetTester tester,
  ) async {
    final composerFocus = await pumpApp(tester);

    await tester.enterText(find.byType(TextField), '/sta');
    await tester.pump();
    await tester.tap(find.text('/status'));
    await tester.pump();

    expect(composerText(tester), '/status');
    expect(find.byType(CommandPalette), findsNothing);
    expect(composerFocus.hasFocus, isTrue);
  });

  testWidgets('picking a command that takes arguments leaves a space', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    await tester.enterText(find.byType(TextField), '/tag');
    await tester.pump();
    expect(find.byType(CommandPalette), findsNothing); // exact name, no menu

    await tester.enterText(find.byType(TextField), '/ca');
    await tester.pump();
    await tester.tap(find.text('/category <list|add|rename|delete> [name]'));
    await tester.pump();

    expect(composerText(tester), '/category ');
    expect(find.byType(CommandPalette), findsNothing);
  });

  testWidgets('the shortcut feeds a working command', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.slash);
    await tester.pump();
    await tester.enterText(find.byType(TextField), '/help');
    await tester.tap(find.byTooltip(AppConfig.sendTooltip));
    await tester.pump();

    expect(find.textContaining('/start <label>'), findsWidgets);
  });
}
