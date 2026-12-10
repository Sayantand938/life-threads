import 'package:sqlite3/sqlite3.dart';

import '../../domain/entities/taxonomy.dart';

/// The shared `#tag` / `@category` registry: both label kinds, by id, so a
/// rename follows every past entry and a delete drops only the link.
class LabelRegistry {
  LabelRegistry(this._db);

  final Database _db;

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

  static Label _label(Row row) =>
      Label(id: row['id'] as int, name: row['name'] as String);
}
