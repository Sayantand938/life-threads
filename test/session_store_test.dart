import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_threads/life_threads.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory dir;
  late String path;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('life_threads_test');
    path = '${dir.path}/sessions.db';
    addTearDown(() => dir.deleteSync(recursive: true));
  });

  test('sessions survive a restart', () {
    final first = SqliteSessionStore.file(path);
    final started = first.start('deep work', DateTime(2026, 12, 6, 9, 30));
    first.stop(started.id!, DateTime(2026, 12, 6, 10, 45));
    first.close();

    final second = SqliteSessionStore.file(path);
    addTearDown(second.close);
    final last = second.lastFinished()!;
    expect(last.label, 'deep work');
    expect(last.start, DateTime(2026, 12, 6, 9, 30));
    expect(last.end, DateTime(2026, 12, 6, 10, 45));
  });

  test('a running session is remembered too', () {
    final first = SqliteSessionStore.memory();
    first.start('email', DateTime(2026, 12, 6, 11, 0));
    expect(first.running()!.label, 'email');
    expect(first.running()!.isRunning, isTrue);
  });

  test('the database itself refuses a second running session', () {
    final store = SqliteSessionStore.memory();
    store.start('one', DateTime(2026, 12, 6, 9, 0));
    expect(
      () => store.start('two', DateTime(2026, 12, 6, 9, 5)),
      throwsA(isA<SqliteException>()),
    );
  });

  test('delete drops the row', () {
    final store = SqliteSessionStore.memory();
    final session = store.start('scratch', DateTime(2026, 12, 6, 9, 0));
    store.delete(session.id!);
    expect(store.running(), isNull);
    expect(store.lastFinished(), isNull);
  });

  test('find reads one entry back by id, tags included', () {
    final store = SqliteSessionStore.memory();
    addTearDown(store.close);
    final tag = store.addLabel(Taxonomy.tag, 'focus');
    final category = store.addLabel(Taxonomy.category, 'work');

    final session = store.start(
      'deep work',
      DateTime(2026, 12, 6, 9, 30),
      categoryId: category.id,
      tagIds: [tag.id],
    );
    store.stop(session.id!, DateTime(2026, 12, 6, 10, 45));

    final found = store.find(session.id!)!;
    expect(found.label, 'deep work');
    expect(found.start, DateTime(2026, 12, 6, 9, 30));
    expect(found.end, DateTime(2026, 12, 6, 10, 45));
    expect(found.category, 'work');
    expect(found.tags, ['focus']);
    expect(store.find(999), isNull);
  });

  test('relabel replaces the label and the marks, keeping the times', () {
    final store = SqliteSessionStore.memory();
    addTearDown(store.close);
    final old = store.addLabel(Taxonomy.tag, 'old');
    final focus = store.addLabel(Taxonomy.tag, 'focus');
    final work = store.addLabel(Taxonomy.category, 'work');
    final home = store.addLabel(Taxonomy.category, 'home');

    final session = store.start(
      'deep work',
      DateTime(2026, 12, 6, 9, 0),
      categoryId: work.id,
      tagIds: [old.id],
    );
    store.relabel(
      session.id!,
      'deep focus',
      categoryId: home.id,
      tagIds: [focus.id],
    );

    final updated = store.find(session.id!)!;
    expect(updated.label, 'deep focus');
    expect(updated.start, DateTime(2026, 12, 6, 9, 0));
    expect(updated.end, isNull);
    expect(updated.category, 'home');
    expect(updated.tags, ['focus']);

    // the links are replaced, not added to
    expect(
      store.labelUse(Taxonomy.tag, old.id),
      0,
      reason: 'the old tag stays in the registry, off the entry',
    );
  });

  test('relabel is all or nothing', () {
    final store = SqliteSessionStore.memory();
    addTearDown(store.close);
    final focus = store.addLabel(Taxonomy.tag, 'focus');
    final session = store.start(
      'deep work',
      DateTime(2026, 12, 6, 9, 0),
      tagIds: [focus.id],
    );

    // 999 is not a tag, so the link is refused and the old label stays
    expect(
      () => store.relabel(session.id!, 'renamed', tagIds: [999]),
      throwsA(isA<SqliteException>()),
    );
    expect(store.find(session.id!)!.label, 'deep work');
    expect(store.find(session.id!)!.tags, ['focus']);
  });

  test('retime moves a time and never clears an end', () {
    final store = SqliteSessionStore.memory();
    addTearDown(store.close);
    final session = store.start('deep work', DateTime(2026, 12, 6, 9, 0));
    store.stop(session.id!, DateTime(2026, 12, 6, 10, 0));

    store.retime(session.id!, end: DateTime(2026, 12, 6, 10, 30));
    expect(store.find(session.id!)!.end, DateTime(2026, 12, 6, 10, 30));

    store.retime(session.id!, start: DateTime(2026, 12, 6, 9, 15));
    expect(store.find(session.id!)!.start, DateTime(2026, 12, 6, 9, 15));

    // no argument leaves the column alone; there is no way to null it and so
    // no way to end up with a second running session
    store.retime(session.id!);
    expect(store.find(session.id!)!.isRunning, isFalse);
  });

  test('an entry whose labels fail to save leaves nothing behind', () {
    final store = SqliteSessionStore.memory();
    addTearDown(store.close);
    final when = DateTime(2026, 12, 6, 9, 0);

    // 999 is not a tag, so the foreign key refuses the link — and the entry has
    // to go with it rather than sit there with some of its labels missing.
    expect(
      () => store.start('half written', when, tagIds: [999]),
      throwsA(isA<SqliteException>()),
    );
    expect(
      () => store.finance.add(
        TransactionKind.expense,
        500,
        'half',
        when,
        tagIds: [999],
      ),
      throwsA(isA<SqliteException>()),
    );
    expect(
      () => store.todos.add('half', when, tagIds: [999]),
      throwsA(isA<SqliteException>()),
    );

    expect(store.running(), isNull);
    expect(store.finance.between(DateTime(2026), DateTime(2027)), isEmpty);
    expect(store.todos.list(), isEmpty);
  });

  test('overlap returns both days of a session that crosses midnight', () {
    final store = SqliteSessionStore.memory();
    final session = store.start('overnight', DateTime(2026, 12, 5, 23, 0));
    store.stop(session.id!, DateTime(2026, 12, 6, 1, 30));

    final now = DateTime(2026, 12, 6, 11, 0);
    final yesterday = store.overlapping(
      DateTime(2026, 12, 5),
      DateTime(2026, 12, 6),
      now,
    );
    final today = store.overlapping(
      DateTime(2026, 12, 6),
      DateTime(2026, 12, 7),
      now,
    );
    expect(yesterday.single.id, session.id);
    expect(today.single.id, session.id);

    // and tomorrow has nothing
    expect(
      store.overlapping(DateTime(2026, 12, 7), DateTime(2026, 12, 8), now),
      isEmpty,
    );
  });

  test('the chat is not in the database', () {
    final store = SqliteSessionStore.file(path);
    store.start('deep work', DateTime(2026, 12, 6, 9, 0));
    store.close();

    final tables = sqlite3
        .open(path)
        .select("select name from sqlite_master where type = 'table'")
        .map((row) => row['name'])
        .where((name) => !name.toString().startsWith('sqlite_'))
        .toList();
    expect(tables.toSet(), {
      'sessions',
      'tags',
      'categories',
      'session_tags',
      'transactions',
      'transaction_tags',
      'todos',
      'todo_tags',
      // the theme choice, not the chat: no message table exists
      'settings',
    });
  });

  test('tags and categories are stored, renamed and removed', () {
    final store = SqliteSessionStore.memory();
    final tag = store.addLabel(Taxonomy.tag, 'focus');
    final category = store.addLabel(Taxonomy.category, 'work');
    expect(store.labels(Taxonomy.tag).single.name, 'focus');
    expect(store.label(Taxonomy.tag, 'FOCUS')?.id, tag.id); // case-insensitive

    final session = store.start(
      'deep work',
      DateTime(2026, 12, 6, 9, 0),
      categoryId: category.id,
      tagIds: [tag.id, tag.id],
    );
    expect(session.category, 'work');
    expect(session.tags, ['focus']);
    expect(store.labelUse(Taxonomy.tag, tag.id), 1);

    store.renameLabel(Taxonomy.tag, tag.id, 'deep');
    expect(store.lastFinished(), isNull); // still running
    expect(store.running()!.tags, ['deep']);

    store.deleteLabel(Taxonomy.tag, tag.id);
    // the link is gone, the session is not
    expect(store.running()!.tags, isEmpty);
    expect(store.running()!.label, 'deep work');

    store.deleteLabel(Taxonomy.category, category.id);
    expect(store.running()!.category, isNull);
  });

  test('an old database gains tags and categories without losing sessions', () {
    // a v0 file: sessions only, as the first release wrote it
    final old = sqlite3.open(path)
      ..execute('''
        create table sessions (
          id integer primary key autoincrement,
          label text not null,
          start_at integer not null,
          end_at integer
        )
      ''')
      ..execute(
        'insert into sessions (label, start_at, end_at) values (?, ?, ?)',
        ['before tags', 1000, 2000],
      );
    old.close();

    final store = SqliteSessionStore.file(path);
    addTearDown(store.close);

    final kept = store.lastFinished()!;
    expect(kept.label, 'before tags');
    expect(kept.category, isNull);
    expect(kept.tags, isEmpty);

    // and the new tables are usable on the migrated file
    final tag = store.addLabel(Taxonomy.tag, 'focus');
    expect(store.labels(Taxonomy.tag).single.id, tag.id);
  });
}
