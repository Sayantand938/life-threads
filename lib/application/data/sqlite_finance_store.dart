import 'package:sqlite3/sqlite3.dart';

import '../../domain/entities/entities.dart';
import '../../domain/repositories/finance_store.dart';
import 'atomic.dart';
import 'mark_links.dart';

/// Money movements. They live in the sessions' database so `#tag` and
/// `@category` mean the same thing in every thread, and amounts are integer
/// minor units so no total ever drifts.
class SqliteFinanceStore implements FinanceStore {
  SqliteFinanceStore(this._db);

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

  @override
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
      linkTags(_db, 'transaction_tags', 'transaction_id', id, tagIds);
    });
    return _hydrate(_db.select('select * from transactions where id = ?', [id]))
        .single;
  }

  @override
  Transaction? find(int id) =>
      _hydrate(_db.select('select * from transactions where id = ?', [id]))
          .firstOrNull;

  /// Replaces an entry's kind, amount, label and marks in one transaction. The
  /// date stays, so a correction never moves money to another day's total.
  @override
  void update(
    int id,
    TransactionKind kind,
    int amount,
    String label, {
    int? categoryId,
    List<int> tagIds = const [],
  }) => atomically(_db, () {
    _db.execute(
      'update transactions set kind = ?, amount = ?, label = ?, '
      'category_id = ? where id = ?',
      [kind.name, amount, label, categoryId, id],
    );
    clearTags(_db, 'transaction_tags', 'transaction_id', id);
    linkTags(_db, 'transaction_tags', 'transaction_id', id, tagIds);
  });

  @override
  void remove(int id) =>
      _db.execute('delete from transactions where id = ?', [id]);

  /// Everything dated inside [from, to), oldest first.
  @override
  List<Transaction> between(DateTime from, DateTime to) => _hydrate(
    _db.select(
      'select * from transactions where at >= ? and at < ? order by at',
      [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
    ),
  );

  /// Money per category and kind inside [from, to), for `/summary`.
  @override
  List<({String category, TransactionKind kind, int minor})> totals(
    DateTime from,
    DateTime to,
  ) => [
    for (final row in _db.select(
      'select coalesce(c.name, ?) as category, t.kind as kind, '
      'sum(t.amount) as minor '
      'from transactions t left join categories c on c.id = t.category_id '
      'where t.at >= ? and t.at < ? '
      'group by c.name, t.kind order by c.name is null, c.name, t.kind',
      [
        FinanceStore.uncategorised,
        from.millisecondsSinceEpoch,
        to.millisecondsSinceEpoch,
      ],
    ))
      (
        category: row['category'] as String,
        kind: TransactionKind.values.byName(row['kind'] as String),
        minor: row['minor'] as int,
      ),
  ];

  /// Attaches the category name and tags to raw rows.
  List<Transaction> _hydrate(List<Row> rows) {
    if (rows.isEmpty) return const [];

    final categories = categoryNames(_db);
    final tags = tagNames(_db, 'transaction_tags', 'transaction_id', [
      for (final row in rows) row['id'] as int,
    ]);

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
