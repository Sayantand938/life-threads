import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_threads/life_threads.dart';
import 'package:life_threads/main.dart';
import 'package:material_ui/material_ui.dart';

/// A memory store carrying one of everything, for the backup round trips.
SessionStore _populated() {
  final store = SessionStore.memory();
  final tag = store.addLabel(Taxonomy.tag, 'focus');
  final category = store.addLabel(Taxonomy.category, 'work');
  final session = store.start(
    'write the settings screen',
    DateTime(2026, 12, 6, 9, 30),
    categoryId: category.id,
    tagIds: [tag.id],
  );
  store.stop(session.id!, DateTime(2026, 12, 6, 10, 45));
  store.finance.add(
    TransactionKind.expense,
    1250,
    'coffee',
    DateTime(2026, 12, 6, 11),
    categoryId: category.id,
    tagIds: [tag.id],
  );
  store.todos.add(
    'ship it',
    DateTime(2026, 12, 6, 12),
    categoryId: category.id,
    tagIds: [tag.id],
  );
  store.setSetting(SessionStore.themeKey, ThemePreset.sage.name);
  return store;
}

void main() {
  group('themes', () {
    test('there are five, each with its own page and accent', () {
      expect(ThemePreset.values, hasLength(5));
      expect({
        for (final preset in ThemePreset.values) preset.page,
      }, hasLength(5));
      expect({
        for (final preset in ThemePreset.values) preset.accent,
      }, hasLength(5));
      expect(ThemePreset.values.where((preset) => preset.dark), hasLength(2));
    });

    test('every preset builds a theme that carries its palette', () {
      for (final preset in ThemePreset.values) {
        final theme = AppTheme.build(preset);
        final palette = theme.extension<Palette>()!;
        expect(palette.paper, preset.page);
        expect(palette.accent, preset.accent);
        expect(palette.ink, preset.text);
        expect(theme.scaffoldBackgroundColor, preset.page);
        expect(
          theme.brightness,
          preset.dark ? Brightness.dark : Brightness.light,
        );
      }
    });

    test('a dark preset flips the text it draws on colour', () {
      for (final preset in ThemePreset.values.where((preset) => preset.dark)) {
        final palette = preset.palette;
        // the bubble is a dark plate, so its text is the light tone
        expect(palette.onOutgoing, preset.text);
        // and the accent is light, so anything on it is a dark tone
        expect(palette.onAccent.computeLuminance(), lessThan(0.1));
      }
      // a light preset keeps the original pair
      final paper = ThemePreset.paper.palette;
      expect(paper.onOutgoing, ThemePreset.paper.page);
      expect(paper.onAccent, Colors.white);
    });

    test('an unknown or missing name falls back to Paper', () {
      expect(ThemePreset.named(null), ThemePreset.paper);
      expect(ThemePreset.named('sepia'), ThemePreset.paper);
      expect(ThemePreset.named('midnight'), ThemePreset.midnight);
    });

    test('the palette survives the theme animation halfway', () {
      final from = ThemePreset.paper.palette;
      final to = ThemePreset.ink.palette;
      final half = from.lerp(to, 0.5);
      expect(half.paper, Color.lerp(from.paper, to.paper, 0.5));
      expect(half, isNot(from));
    });
  });

  group('settings', () {
    late Directory dir;
    late String path;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('life_threads_settings');
      path = '${dir.path}/sessions.db';
      addTearDown(() => dir.deleteSync(recursive: true));
    });

    test('a choice is remembered across a restart', () {
      final first = SessionStore.file(path);
      expect(first.setting(SessionStore.themeKey), isNull);
      first.setSetting(SessionStore.themeKey, ThemePreset.midnight.name);
      first.setSetting(SessionStore.themeKey, ThemePreset.sage.name);
      first.close();

      final second = SessionStore.file(path);
      addTearDown(second.close);
      expect(second.setting(SessionStore.themeKey), 'sage');
      expect(
        ThemePreset.named(second.setting(SessionStore.themeKey)),
        ThemePreset.sage,
      );
    });
  });

  group('backup', () {
    test('a restore is a copy, ids and labels included', () {
      final source = _populated();
      final json = source.backup();
      final restored = SessionStore.memory();
      final counts = restored.restore(json);

      expect(counts['sessions'], 1);
      expect(counts['transactions'], 1);
      expect(counts['todos'], 1);
      expect(counts['session_tags'], 1);
      expect(counts['tags'], 1);
      expect(counts['categories'], 1);

      final session = restored
          .overlapping(
            DateTime(2026, 12, 6),
            DateTime(2026, 12, 7),
            DateTime(2026, 12, 6, 23),
          )
          .single;
      expect(session.id, source.lastFinished()!.id);
      expect(session.label, 'write the settings screen');
      expect(session.start, DateTime(2026, 12, 6, 9, 30));
      expect(session.end, DateTime(2026, 12, 6, 10, 45));
      expect(session.category, 'work');
      expect(session.tags, ['focus']);

      final entry = restored.finance
          .between(DateTime(2026, 12, 6), DateTime(2026, 12, 7))
          .single;
      expect(entry.amount, 1250);
      expect(entry.category, 'work');
      expect(entry.tags, ['focus']);

      final todo = restored.todos.list().single;
      expect(todo.text, 'ship it');
      expect(todo.tags, ['focus']);

      expect(restored.setting(SessionStore.themeKey), 'sage');
    });

    test('a restore replaces what was there instead of adding to it', () {
      final json = _populated().backup();
      final target = SessionStore.memory();
      target.todos.add('something older', DateTime(2026, 1, 1));
      target.start('an older session', DateTime(2026, 1, 1, 9));

      target.restore(json);

      expect(target.todos.list().single.text, 'ship it');
      expect(target.running(), isNull);
      expect(
        target.overlapping(
          DateTime(2026, 1, 1),
          DateTime(2026, 1, 2),
          DateTime(2026, 1, 2),
        ),
        isEmpty,
      );
    });

    test('a payload that is not ours is refused and changes nothing', () {
      final store = SessionStore.memory();
      store.todos.add('keep me', DateTime(2026, 12, 6));

      expect(() => store.restore('not json at all'), throwsFormatException);
      expect(
        () => store.restore(jsonEncode({'app': 'other', 'tables': {}})),
        throwsFormatException,
      );
      // a backup a newer version wrote: refused rather than half understood
      expect(
        () => store.restore(
          jsonEncode({'app': 'life_threads', 'version': 2, 'tables': {}}),
        ),
        throwsFormatException,
      );
      // a hand-edited row cannot smuggle a column, and therefore no SQL, in
      expect(
        () => store.restore(
          jsonEncode({
            'app': 'life_threads',
            'tables': {
              'todos': [
                {
                  'id': 1,
                  'text': 'x',
                  'created_at': 0,
                  'done_at': null,
                  'category_id': null,
                  'evil) values (1); drop table todos; --': 1,
                },
              ],
            },
          }),
        ),
        throwsFormatException,
      );

      expect(store.todos.list().single.text, 'keep me');
    });

    test('a failed restore rolls back, leaving the old rows in place', () {
      final store = SessionStore.memory();
      store.todos.add('keep me', DateTime(2026, 12, 6));
      // a real column, but a row that breaks the check constraint on amount
      final broken = jsonEncode({
        'app': 'life_threads',
        'tables': {
          'transactions': [
            {
              'id': 1,
              'kind': 'expense',
              'amount': 0,
              'label': 'impossible',
              'at': 0,
              'category_id': null,
            },
          ],
        },
      });

      expect(() => store.restore(broken), throwsA(isA<Exception>()));
      expect(store.todos.list().single.text, 'keep me');
    });
  });

  group('settings screen', () {
    testWidgets('lists the five themes and repaints the app on a tap', (
      tester,
    ) async {
      final sessions = SessionStore.memory();
      await tester.pumpWidget(LifeThreadsApp(sessions: sessions));

      await tester.tap(find.byTooltip(AppConfig.settingsTooltip));
      await tester.pumpAndSettle();
      expect(find.text(AppConfig.settingsTitle), findsOneWidget);
      for (final preset in ThemePreset.values) {
        expect(find.text(preset.label), findsOneWidget);
      }

      await tester.tap(find.text(ThemePreset.midnight.label));
      await tester.pumpAndSettle();

      // remembered, and the app is painting it now
      expect(sessions.setting(SessionStore.themeKey), 'midnight');
      expect(
        tester
            .widget<MaterialApp>(find.byType(MaterialApp))
            .theme
            ?.extension<Palette>()
            ?.paper,
        ThemePreset.midnight.page,
      );

      // and it is the theme a fresh start opens with
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(LifeThreadsApp(sessions: sessions));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<MaterialApp>(find.byType(MaterialApp))
            .theme
            ?.extension<Palette>()
            ?.paper,
        ThemePreset.midnight.page,
      );
    });
  });
}
