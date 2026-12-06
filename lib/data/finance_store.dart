import 'package:sqlite3/sqlite3.dart';

import '../models/models.dart';
import 'atomic.dart';

/// Money movements. They live in the sessions' database so `#tag` and
/// `@category` mean the same thing in every thread, and amounts are integer
/// minor units so no total ever drifts.
class FinanceStore {
  FinanceStore(this._db);

  final Database _db;

  /// Runs on every open: only tables are added, so no schema version is needed.
  static void createTables(Database db) {
    db
      ..execute('''
        create table if not exists transactions (
          id integer primary key autoincrement,
          kind text not null check (kind in ('income', 'expense')),
          amount integer not null check (amount > 0), -- minor units
          label text not null,
          at integer not null,                       -- ms since epoch
          category_id integer references categories(id) on delete set null
        );
      ''')
      ..execute(
        'create index if not exists transactions_by_at on transactions(at);',
      )
      ..execute('''
        create table if not exists transaction_tags (
          transaction_id integer not null references transactions(id) on delete cascade,
          tag_id integer not null references tags(id) on delete cascade,
          primary key (transaction_id, tag_id)
        );
      ''');
  }

  Transaction add(
    TransactionKind kind,
    int amount,
    String label,
    DateTime at, {
    int? categoryId,
    List<int> tagIds = const [],
  }) {
    // one transaction, so a bad tag id leaves no entry behind
    late final int id;
    atomically(_db, () {
      _db.execute(
        'insert into transactions (kind, amount, label, at, category_id) '
        'values (?, ?, ?, ?, ?)',
        [kind.name, amount, label, at.millisecondsSinceEpoch, categoryId],
      );
      id = _db.lastInsertRowId;
      for (final tagId in tagIds) {
        _db.execute(
          'insert or ignore into transaction_tags (transaction_id, tag_id) '
          'values (?, ?)',
          [id, tagId],
        );
      }
    });
    return _hydrate(_db.select('select * from transactions where id = ?', [id]))
        .single;
  }

  /// Everything dated inside [from, to), oldest first.
  List<Transaction> between(DateTime from, DateTime to) => _hydrate(
    _db.select(
      'select * from transactions where at >= ? and at < ? order by at',
      [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
    ),
  );

  /// Attaches the category name and tags to raw rows.
  List<Transaction> _hydrate(List<Row> rows) {
    if (rows.isEmpty) return const [];

    final categories = {
      for (final row in _db.select('select id, name from categories'))
        row['id'] as int: row['name'] as String,
    };
    final ids = rows.map((row) => row['id'] as int).toList();
    final tags = <int, List<String>>{};
    final marks = List.filled(ids.length, '?').join(', ');
    for (final row in _db.select(
      'select tt.transaction_id as id, t.name as name from transaction_tags tt '
      'join tags t on t.id = tt.tag_id '
      'where tt.transaction_id in ($marks) order by t.name',
      ids,
    )) {
      (tags[row['id'] as int] ??= []).add(row['name'] as String);
    }

    return [
      for (final row in rows)
        Transaction(
          id: row['id'] as int,
          kind: TransactionKind.values.byName(row['kind'] as String),
          amount: row['amount'] as int,
          label: row['label'] as String,
          at: DateTime.fromMillisecondsSinceEpoch(row['at'] as int),
          category: switch (row['category_id'] as int?) {
            final id? => categories[id],
            null => null,
          },
          tags: tags[row['id'] as int] ?? const [],
        ),
    ];
  }
}
