import 'package:flutter_test/flutter_test.dart';
import 'package:life_threads/life_threads.dart';
import 'package:sqlite3/sqlite3.dart';

/// `lib/data/mark_links.dart` builds SQL from a table and column name, which is
/// the one thing in the data layer a compiler cannot check. These tests pin the
/// guard and the SQL each helper writes.
void main() {
  late Database db;

  setUp(() {
    db = sqlite3.openInMemory()
      ..execute('''
        create table tags (id integer primary key autoincrement,
                           name text not null unique collate nocase)
      ''')
      ..execute('''
        create table categories (id integer primary key autoincrement,
                                 name text not null unique collate nocase)
      ''')
      ..execute('''
        create table session_tags (
          session_id integer not null,
          tag_id integer not null,
          primary key (session_id, tag_id)
        )
      ''');
  });
  tearDown(() => db.close());

  test('a name that is not a bare SQL identifier is refused', () {
    expect(identifier('session_tags'), 'session_tags');
    for (final name in [
      '',
      'session tags',
      'session_tags; drop table tags',
      'Session_Tags',
      'session-tags',
    ]) {
      expect(() => identifier(name), throwsArgumentError, reason: name);
      expect(
        () => linkTags(db, name, 'session_id', 1, const [1]),
        throwsArgumentError,
      );
      expect(() => clearTags(db, name, 'session_id', 1), throwsArgumentError);
      expect(
        () => tagNames(db, 'session_tags', name, const [1]),
        throwsArgumentError,
      );
    }
  });

  test('links, names and clears the tags of one entry', () {
    db
      ..execute("insert into tags (id, name) values (1, 'focus')")
      ..execute("insert into tags (id, name) values (2, 'deep')")
      ..execute("insert into categories (id, name) values (1, 'work')");

    // the same tag twice is one row
    linkTags(db, 'session_tags', 'session_id', 7, const [1, 2, 1]);
    expect(tagNames(db, 'session_tags', 'session_id', const [7]), {
      7: ['deep', 'focus'],
    });
    expect(categoryNames(db), {1: 'work'});

    // an entry with no links is absent, not an empty list
    expect(tagNames(db, 'session_tags', 'session_id', const [8]), isEmpty);

    clearTags(db, 'session_tags', 'session_id', 7);
    expect(tagNames(db, 'session_tags', 'session_id', const [7]), isEmpty);
  });
}
