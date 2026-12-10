import 'package:sqlite3/sqlite3.dart';

import 'sqlite_finance_store.dart';
import 'sqlite_todo_store.dart';

/// The sessions database schema, additive only: `user_version` tracks
/// v0 -> v1, everything since is `create table if not exists` on every open.
/// The `one_running` trigger makes a second running session impossible.
void createSessionSchema(Database db) {
  db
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

  if (db.userVersion < 1) {
    db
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
  SqliteFinanceStore.createTables(db);
  SqliteTodoStore.createTables(db);
  db.execute('''
    create table if not exists settings (
      key   text primary key,
      value text not null
    );
  ''');
}
