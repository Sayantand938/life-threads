import 'package:sqlite3/sqlite3.dart';

import '../models/models.dart';
import 'atomic.dart';

/// The todo list, in the sessions' database so the labels are shared and an
/// `@category` means the same in every thread.
class TodoStore {
  TodoStore(this._db);

  final Database _db;

  /// Runs on every open: only tables are added, so no schema version is needed.
  static void createTables(Database db) {
    db
      ..execute('''
        create table if not exists todos (
          id integer primary key autoincrement,
          text text not null,
          created_at integer not null,                -- ms since epoch
          done_at integer,                            -- null while open
          category_id integer references categories(id) on delete set null
        );
      ''')
      ..execute('''
        create table if not exists todo_tags (
          todo_id integer not null references todos(id) on delete cascade,
          tag_id integer not null references tags(id) on delete cascade,
          primary key (todo_id, tag_id)
        );
      ''');
  }

  Todo add(
    String text,
    DateTime at, {
    int? categoryId,
    List<int> tagIds = const [],
  }) {
    // one transaction, so a bad tag id leaves no task behind
    late final int id;
    atomically(_db, () {
      _db.execute(
        'insert into todos (text, created_at, category_id) values (?, ?, ?)',
        [text, at.millisecondsSinceEpoch, categoryId],
      );
      id = _db.lastInsertRowId;
      for (final tagId in tagIds) {
        _db.execute(
          'insert or ignore into todo_tags (todo_id, tag_id) values (?, ?)',
          [id, tagId],
        );
      }
    });
    return find(id)!;
  }

  /// Oldest first; [done] null lists open and finished alike.
  List<Todo> list({bool? done}) => _hydrate(
    _db.select(switch (done) {
      true => 'select * from todos where done_at is not null order by id',
      false => 'select * from todos where done_at is null order by id',
      null => 'select * from todos order by id',
    }),
  );

  Todo? find(int id) =>
      _hydrate(_db.select('select * from todos where id = ?', [id]))
          .firstOrNull;

  /// Replaces a task's text and marks in one transaction; its state stays.
  void edit(
    int id,
    String text, {
    int? categoryId,
    List<int> tagIds = const [],
  }) => atomically(_db, () {
    _db.execute('update todos set text = ?, category_id = ? where id = ?', [
      text,
      categoryId,
      id,
    ]);
    _db.execute('delete from todo_tags where todo_id = ?', [id]);
    for (final tagId in tagIds) {
      _db.execute(
        'insert or ignore into todo_tags (todo_id, tag_id) values (?, ?)',
        [id, tagId],
      );
    }
  });

  void complete(int id, DateTime at) => _db.execute(
    'update todos set done_at = ? where id = ?',
    [at.millisecondsSinceEpoch, id],
  );

  /// Puts a finished task back on the open list — `/undone`'s one write.
  void reopen(int id) =>
      _db.execute('update todos set done_at = null where id = ?', [id]);

  /// Writes a deleted task back as it was: [add] would stamp today's date and
  /// lose the fact that it was finished. The id cannot be kept, so the caller
  /// names the new one.
  Todo restoreTask(
    String text,
    DateTime createdAt, {
    DateTime? doneAt,
    int? categoryId,
    List<int> tagIds = const [],
  }) {
    // one transaction, so a bad tag id leaves no half-restored task
    late final int id;
    atomically(_db, () {
      _db.execute(
        'insert into todos (text, created_at, done_at, category_id) '
        'values (?, ?, ?, ?)',
        [
          text,
          createdAt.millisecondsSinceEpoch,
          doneAt?.millisecondsSinceEpoch,
          categoryId,
        ],
      );
      id = _db.lastInsertRowId;
      for (final tagId in tagIds) {
        _db.execute(
          'insert or ignore into todo_tags (todo_id, tag_id) values (?, ?)',
          [id, tagId],
        );
      }
    });
    return find(id)!;
  }

  void remove(int id) => _db.execute('delete from todos where id = ?', [id]);

  /// Attaches the category name and tags to raw rows.
  List<Todo> _hydrate(List<Row> rows) {
    if (rows.isEmpty) return const [];

    final categories = {
      for (final row in _db.select('select id, name from categories'))
        row['id'] as int: row['name'] as String,
    };
    final ids = rows.map((row) => row['id'] as int).toList();
    final tags = <int, List<String>>{};
    final marks = List.filled(ids.length, '?').join(', ');
    for (final row in _db.select(
      'select tt.todo_id as id, t.name as name from todo_tags tt '
      'join tags t on t.id = tt.tag_id '
      'where tt.todo_id in ($marks) order by t.name',
      ids,
    )) {
      (tags[row['id'] as int] ??= []).add(row['name'] as String);
    }

    return [
      for (final row in rows)
        Todo(
          id: row['id'] as int,
          text: row['text'] as String,
          createdAt: DateTime.fromMillisecondsSinceEpoch(
            row['created_at'] as int,
          ),
          doneAt: switch (row['done_at'] as int?) {
            final at? => DateTime.fromMillisecondsSinceEpoch(at),
            null => null,
          },
          category: switch (row['category_id'] as int?) {
            final id? => categories[id],
            null => null,
          },
          tags: tags[row['id'] as int] ?? const [],
        ),
    ];
  }
}
