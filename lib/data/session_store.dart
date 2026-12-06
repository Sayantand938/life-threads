import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import '../models/models.dart';
import 'atomic.dart';
import 'finance_store.dart';
import 'todo_store.dart';
import 'undo.dart';

/// Session storage and the `#tag` / `@category` registry every bot shares. The
/// money and todo tables live in the same file, behind [finance] and [todos], so
/// a label renamed here is renamed in every thread. Chat messages are not
/// stored: nothing anyone types is written to disk.
class SessionStore {
  SessionStore._(this._db) {
    _db.execute('pragma foreign_keys = on');
    _migrate();
  }

  /// Opens `sessions.db` in the platform's app-support directory.
  static Future<SessionStore> open() async {
    final dir = await getApplicationSupportDirectory();
    return SessionStore.file(p.join(dir.path, 'sessions.db'));
  }

  /// Opens (or creates, or migrates) a database file.
  factory SessionStore.file(String path) {
    Directory(p.dirname(path)).createSync(recursive: true);
    return SessionStore._(sqlite3.open(path));
  }

  /// Throwaway store, used by tests.
  factory SessionStore.memory() => SessionStore._(sqlite3.openInMemory());

  final Database _db;

  /// Money movements, in the same database so the labels are shared.
  late final finance = FinanceStore(_db);

  /// The todo list, likewise.
  late final todos = TodoStore(_db);

  /// The last destructive action, shared by the three bots: one store, one
  /// `/undo`. In memory only, so it dies with the process.
  late final undo = Undo();

  void close() => _db.close();

  /// Schema versions are additive; `user_version` says how far a file has come.
  void _migrate() {
    _db
      ..execute('''
        create table if not exists sessions (
          id integer primary key autoincrement,
          label text not null,
          start_at integer not null, -- ms since epoch, UTC
          end_at integer             -- null while the session is running
        );
      ''')
      ..execute(
        'create index if not exists sessions_by_start on sessions(start_at);',
      )
      // One running session at a time, enforced by the database and not only
      // by the handler, so a second /start cannot slip through.
      ..execute('''
        create trigger if not exists one_running
        before insert on sessions
        when new.end_at is null and exists (select 1 from sessions where end_at is null)
        begin
          select raise(abort, 'a session is already running');
        end;
      ''');

    if (_db.userVersion < 1) {
      _db
        ..execute('''
          create table if not exists tags (
            id integer primary key autoincrement,
            name text not null unique collate nocase
          );
        ''')
        ..execute('''
          create table if not exists categories (
            id integer primary key autoincrement,
            name text not null unique collate nocase
          );
        ''')
        ..execute(
          'alter table sessions add column category_id integer '
          'references categories(id) on delete set null;',
        )
        ..execute('''
          create table if not exists session_tags (
            session_id integer not null references sessions(id) on delete cascade,
            tag_id integer not null references tags(id) on delete cascade,
            primary key (session_id, tag_id)
          );
        ''')
        ..userVersion = 1;
    }

    // Purely additive tables, so they are created on every open and need no
    // version of their own.
    FinanceStore.createTables(_db);
    TodoStore.createTables(_db);
    _db.execute('''
      create table if not exists settings (
        key   text primary key,
        value text not null
      );
    ''');
  }

  /// The key the chosen [ThemePreset] is remembered under.
  static const themeKey = 'theme';

  // Settings --------------------------------------------------------------

  /// One preference, or null when it was never set.
  String? setting(String key) =>
      _db.select('select value from settings where key = ?', [
            key,
          ]).firstOrNull?['value']
          as String?;

  void setSetting(String key, String value) => _db.execute(
    'insert into settings (key, value) values (?, ?) '
    'on conflict(key) do update set value = excluded.value',
    [key, value],
  );

  // Backup ----------------------------------------------------------------

  /// The tables the app owns, in the order a restore must insert them: a label
  /// before what carries it, a parent before its link rows.
  static const backupTables = [
    'tags',
    'categories',
    'sessions',
    'transactions',
    'todos',
    'session_tags',
    'transaction_tags',
    'todo_tags',
    'settings',
  ];

  /// The whole database as one JSON object, ids included, so a restore is a
  /// copy rather than a merge.
  String backup() => const JsonEncoder.withIndent('  ').convert({
    'app': 'life_threads',
    'version': 1,
    'exportedAt': DateTime.now().toUtc().toIso8601String(),
    'tables': {
      for (final table in backupTables)
        table: [
          for (final row in _db.select('select * from $table'))
            Map<String, Object?>.from(row),
        ],
    },
  });

  /// Replaces every table with the rows in [json], all or nothing, and returns
  /// the row count per table. Throws [FormatException] when the payload is not
  /// a Life Threads backup, or comes from a newer version of it; nothing is
  /// touched in either case.
  Map<String, int> restore(String json) {
    final data = jsonDecode(json);
    if (data is! Map ||
        data['app'] != 'life_threads' ||
        data['tables'] is! Map) {
      throw const FormatException('Not a Life Threads backup.');
    }
    // A newer app may write tables and columns this one has never heard of; a
    // partial restore of that is worse than none.
    if (data['version'] case final int version when version > 1) {
      throw FormatException(
        'That backup is from a newer version of the app ($version).',
      );
    }
    final tables = data['tables'] as Map;

    // Check every row against the real columns before deleting anything, so an
    // edited file cannot inject SQL or half-replace the database.
    final rows = <String, List<Map<Object?, Object?>>>{};
    for (final table in backupTables) {
      final columns = {
        for (final column in _db.select('pragma table_info($table)'))
          column['name'],
      };
      final tableRows = tables[table] ?? const [];
      if (tableRows is! List) {
        throw FormatException('"$table" is not a list of rows.');
      }
      for (final row in tableRows) {
        if (row is! Map || !columns.containsAll(row.keys)) {
          throw FormatException(
            'A "$table" row has a column that is not in '
            'the database.',
          );
        }
      }
      rows[table] = tableRows.cast<Map<Object?, Object?>>();
    }

    _db.execute('begin');
    try {
      for (final table in backupTables.reversed) {
        _db.execute('delete from $table');
      }
      for (final table in backupTables) {
        for (final row in rows[table]!) {
          final columns = row.keys.map((column) => column as String).toList();
          _db.execute(
            'insert into $table (${columns.join(', ')}) values '
            '(${List.filled(columns.length, '?').join(', ')})',
            [for (final column in columns) row[column]],
          );
        }
      }
      _db.execute('commit');
    } catch (_) {
      _db.execute('rollback');
      rethrow;
    }
    return {for (final table in backupTables) table: rows[table]!.length};
  }

  // Labels -----------------------------------------------------------------

  List<Label> labels(Taxonomy kind) => _db
      .select('select id, name from ${kind.table} order by name')
      .map(_label)
      .toList();

  Label? label(Taxonomy kind, String name) {
    final rows = _db.select(
      'select id, name from ${kind.table} where name = ? collate nocase',
      [name],
    );
    return rows.isEmpty ? null : _label(rows.first);
  }

  Label addLabel(Taxonomy kind, String name) {
    _db.execute('insert into ${kind.table} (name) values (?)', [name]);
    return label(kind, name)!;
  }

  void renameLabel(Taxonomy kind, int id, String name) =>
      _db.execute('update ${kind.table} set name = ? where id = ?', [name, id]);

  void deleteLabel(Taxonomy kind, int id) =>
      _db.execute('delete from ${kind.table} where id = ?', [id]);

  /// How many entries carry this label — reported before deleting it, and
  /// counted across all three tables so no thread is left out.
  int labelUse(Taxonomy kind, int id) {
    final sql = kind == Taxonomy.tag
        ? 'select (select count(*) from session_tags where tag_id = ?) '
              '+ (select count(*) from transaction_tags where tag_id = ?) '
              '+ (select count(*) from todo_tags where tag_id = ?) as n'
        : 'select (select count(*) from sessions where category_id = ?) '
              '+ (select count(*) from transactions where category_id = ?) '
              '+ (select count(*) from todos where category_id = ?) as n';
    return _db.select(sql, [id, id, id]).first['n'] as int;
  }

  // Sessions ---------------------------------------------------------------

  TimeSession? running() =>
      _one('select * from sessions where end_at is null limit 1');

  TimeSession? lastFinished() => _one(
    'select * from sessions where end_at is not null order by end_at desc limit 1',
  );

  TimeSession? find(int id) =>
      _one('select * from sessions where id = ?', [id]);

  TimeSession start(
    String label,
    DateTime at, {
    int? categoryId,
    List<int> tagIds = const [],
  }) {
    // one transaction, so a bad tag id leaves no session behind
    late final int id;
    atomically(_db, () {
      _db.execute(
        'insert into sessions (label, start_at, category_id) values (?, ?, ?)',
        [label, at.millisecondsSinceEpoch, categoryId],
      );
      id = _db.lastInsertRowId;
      for (final tagId in tagIds) {
        _db.execute(
          'insert or ignore into session_tags (session_id, tag_id) '
          'values (?, ?)',
          [id, tagId],
        );
      }
    });
    return _one('select * from sessions where id = ?', [id])!;
  }

  /// Writes a deleted entry back with the times it had. The id cannot be kept
  /// (`sessions` counts rows), so the caller names the new one.
  TimeSession restoreSession(
    String label,
    DateTime start,
    DateTime end, {
    int? categoryId,
    List<int> tagIds = const [],
  }) {
    // one transaction, so a bad tag id leaves no half-restored entry
    late final int id;
    atomically(_db, () {
      _db.execute(
        'insert into sessions (label, start_at, end_at, category_id) '
        'values (?, ?, ?, ?)',
        [
          label,
          start.millisecondsSinceEpoch,
          end.millisecondsSinceEpoch,
          categoryId,
        ],
      );
      id = _db.lastInsertRowId;
      for (final tagId in tagIds) {
        _db.execute(
          'insert or ignore into session_tags (session_id, tag_id) '
          'values (?, ?)',
          [id, tagId],
        );
      }
    });
    return _one('select * from sessions where id = ?', [id])!;
  }

  void stop(int id, DateTime at) => _db.execute(
    'update sessions set end_at = ? where id = ?',
    [at.millisecondsSinceEpoch, id],
  );

  /// Clears an entry's end so it runs again, for undoing a `/stop`. False when
  /// a session already is: `one_running` guards inserts only, so this check is
  /// the guard. [retime] deliberately cannot clear the end.
  bool reopen(int id) {
    if (running() != null) return false;
    _db.execute('update sessions set end_at = null where id = ?', [id]);
    return true;
  }

  /// Replaces an entry's label and marks, leaving its times alone — so it works
  /// on a running session too. One transaction: a bad tag id cannot leave the
  /// session with half its tags.
  void relabel(
    int id,
    String label, {
    int? categoryId,
    List<int> tagIds = const [],
  }) => atomically(_db, () {
    _db.execute('update sessions set label = ?, category_id = ? where id = ?', [
      label,
      categoryId,
      id,
    ]);
    _db.execute('delete from session_tags where session_id = ?', [id]);
    for (final tagId in tagIds) {
      _db.execute(
        'insert or ignore into session_tags (session_id, tag_id) '
        'values (?, ?)',
        [id, tagId],
      );
    }
  });

  /// Moves an entry's absolute start and/or end. The end is never cleared: the
  /// `one_running` trigger guards inserts only, so an update that nulled
  /// `end_at` would leave two running rows.
  void retime(int id, {DateTime? start, DateTime? end}) => _db.execute(
    'update sessions set start_at = coalesce(?, start_at), '
    'end_at = coalesce(?, end_at) where id = ?',
    [start?.millisecondsSinceEpoch, end?.millisecondsSinceEpoch, id],
  );

  void delete(int id) => _db.execute('delete from sessions where id = ?', [id]);

  /// Every session that overlaps [from, to), with running ones measured to [now].
  List<TimeSession> overlapping(
    DateTime from,
    DateTime to,
    DateTime now,
  ) => _hydrate(
    _db.select(
      'select * from sessions where start_at < ? and coalesce(end_at, ?) > ? '
      'order by start_at',
      [
        to.millisecondsSinceEpoch,
        now.millisecondsSinceEpoch,
        from.millisecondsSinceEpoch,
      ],
    ),
  );

  // Mapping ----------------------------------------------------------------

  TimeSession? _one(String sql, [List<Object?> params = const []]) =>
      _hydrate(_db.select(sql, params)).firstOrNull;

  static Label _label(Row row) =>
      Label(id: row['id'] as int, name: row['name'] as String);

  /// Attaches the category name and tags to raw session rows.
  List<TimeSession> _hydrate(List<Row> rows) {
    if (rows.isEmpty) return const [];

    final categories = {
      for (final row in _db.select('select id, name from categories'))
        row['id'] as int: row['name'] as String,
    };
    final ids = rows.map((row) => row['id'] as int).toList();
    final tags = <int, List<String>>{};
    final marks = List.filled(ids.length, '?').join(', ');
    for (final row in _db.select(
      'select st.session_id as session_id, t.name as name from session_tags st '
      'join tags t on t.id = st.tag_id '
      'where st.session_id in ($marks) order by t.name',
      ids,
    )) {
      (tags[row['session_id'] as int] ??= []).add(row['name'] as String);
    }

    return [
      for (final row in rows)
        TimeSession(
          id: row['id'] as int,
          label: row['label'] as String,
          start: DateTime.fromMillisecondsSinceEpoch(row['start_at'] as int),
          end: switch (row['end_at'] as int?) {
            final end? => DateTime.fromMillisecondsSinceEpoch(end),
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
