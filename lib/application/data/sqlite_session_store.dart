import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../domain/entities/entities.dart';
import '../../domain/repositories/session_store.dart';
import '../../domain/services/undo.dart';
import 'atomic.dart';
import 'database_backup.dart';
import 'label_registry.dart';
import 'mark_links.dart';
import 'session_schema.dart';
import 'sqlite_finance_store.dart';
import 'sqlite_todo_store.dart';

/// The SQLite [SessionStore]: sessions, money and todos in one file, so a
/// label renamed here is renamed in every thread. Schema, backup and the
/// label registry live beside it (`session_schema.dart`,
/// `database_backup.dart`, `label_registry.dart`); this class is the sessions
/// themselves plus the wiring of the three stores over one database.
class SqliteSessionStore implements SessionStore {
  SqliteSessionStore._(this._db) {
    _db.execute('pragma foreign_keys = on');
    createSessionSchema(_db);
  }

  /// Opens (or creates, or migrates) a database file.
  ///
  /// Finding the file is the caller's job: the GUI asks path_provider
  /// (`session_store_open.dart`), the headless CLI works it out from
  /// the environment (`bin/life_threads.dart`) — neither needs this
  /// file to import Flutter.
  factory SqliteSessionStore.file(String path) {
    Directory(p.dirname(path)).createSync(recursive: true);
    return SqliteSessionStore._(sqlite3.open(path));
  }

  /// Throwaway store, used by tests.
  factory SqliteSessionStore.memory() =>
      SqliteSessionStore._(sqlite3.openInMemory());

  final Database _db;

  @override
  late final finance = SqliteFinanceStore(_db);

  @override
  late final todos = SqliteTodoStore(_db);

  @override
  late final undo = Undo();

  late final _labels = LabelRegistry(_db);

  @override
  void close() => _db.close();

  // Settings --------------------------------------------------------------

  @override
  String? setting(String key) =>
      _db.select('select value from settings where key = ?', [
            key,
          ]).firstOrNull?['value']
          as String?;

  @override
  void setSetting(String key, String value) => _db.execute(
    'insert into settings (key, value) values (?, ?) '
    'on conflict(key) do update set value = excluded.value',
    [key, value],
  );

  // Backup ----------------------------------------------------------------

  @override
  String backup() => backupDatabase(_db);

  @override
  Map<String, int> restore(String json) => restoreDatabase(_db, json);

  // Labels ----------------------------------------------------------------

  @override
  List<Label> labels(Taxonomy kind) => _labels.labels(kind);

  @override
  Label? label(Taxonomy kind, String name) => _labels.label(kind, name);

  @override
  Label addLabel(Taxonomy kind, String name) => _labels.addLabel(kind, name);

  @override
  void renameLabel(Taxonomy kind, int id, String name) =>
      _labels.renameLabel(kind, id, name);

  @override
  void deleteLabel(Taxonomy kind, int id) => _labels.deleteLabel(kind, id);

  @override
  int labelUse(Taxonomy kind, int id) => _labels.labelUse(kind, id);

  // Sessions --------------------------------------------------------------

  @override
  TimeSession? running() =>
      _one('select * from sessions where end_at is null limit 1');

  @override
  TimeSession? lastFinished() => _one(
    'select * from sessions where end_at is not null order by end_at desc limit 1',
  );

  @override
  TimeSession? find(int id) =>
      _one('select * from sessions where id = ?', [id]);

  @override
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
      linkTags(_db, 'session_tags', 'session_id', id, tagIds);
    });
    return _one('select * from sessions where id = ?', [id])!;
  }

  @override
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
      linkTags(_db, 'session_tags', 'session_id', id, tagIds);
    });
    return _one('select * from sessions where id = ?', [id])!;
  }

  @override
  void stop(int id, DateTime at) => _db.execute(
    'update sessions set end_at = ? where id = ?',
    [at.millisecondsSinceEpoch, id],
  );

  @override
  bool reopen(int id) {
    if (running() != null) return false;
    _db.execute('update sessions set end_at = null where id = ?', [id]);
    return true;
  }

  @override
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
    clearTags(_db, 'session_tags', 'session_id', id);
    linkTags(_db, 'session_tags', 'session_id', id, tagIds);
  });

  @override
  void retime(int id, {DateTime? start, DateTime? end}) => _db.execute(
    'update sessions set start_at = coalesce(?, start_at), '
    'end_at = coalesce(?, end_at) where id = ?',
    [start?.millisecondsSinceEpoch, end?.millisecondsSinceEpoch, id],
  );

  @override
  void delete(int id) => _db.execute('delete from sessions where id = ?', [id]);

  @override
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

  // Mapping ---------------------------------------------------------------

  TimeSession? _one(String sql, [List<Object?> params = const []]) =>
      _hydrate(_db.select(sql, params)).firstOrNull;

  /// Attaches the category name and tags to raw session rows.
  List<TimeSession> _hydrate(List<Row> rows) {
    if (rows.isEmpty) return const [];

    final categories = categoryNames(_db);
    final tags = tagNames(_db, 'session_tags', 'session_id', [
      for (final row in rows) row['id'] as int,
    ]);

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
