import 'package:sqlite3/sqlite3.dart';

/// The `#tag` / `@category` idiom the three stores share: every entry table
/// joins the same `tags` / `categories` registry through its own link table
/// (`session_tags`, `transaction_tags`, `todo_tags`), so the SQL that writes a
/// link and reads the names back lives here once.
///
/// A store passes its own column names — `session_tags` / `session_id` — which
/// is why [identifier] checks them: SQL cannot bind a table name, so the four
/// names every caller interpolates must at least be a plain SQL identifier.
/// All callers pass a literal, so a rejected one is a bug, not user input.

final _plainName = RegExp(r'^[a-z_][a-z0-9_]*$');

/// [name] when it is a bare lower-case SQL identifier, else an [ArgumentError].
String identifier(String name) {
  if (!_plainName.hasMatch(name)) {
    throw ArgumentError.value(name, 'identifier', 'not a plain SQL name');
  }
  return name;
}

/// Links [entryId] to each id in [tagIds]; duplicates collapse on the link
/// table's primary key, so the same tag twice is one row.
void linkTags(
  Database db,
  String linkTable,
  String ownerColumn,
  int entryId,
  List<int> tagIds,
) {
  final table = identifier(linkTable);
  final column = identifier(ownerColumn);
  for (final tagId in tagIds) {
    db.execute(
      'insert or ignore into $table ($column, tag_id) values (?, ?)',
      [entryId, tagId],
    );
  }
}

/// Drops every tag link [entryId] has, for a relabel that writes the new set.
void clearTags(
  Database db,
  String linkTable,
  String ownerColumn,
  int entryId,
) => db.execute(
  'delete from ${identifier(linkTable)} '
  'where ${identifier(ownerColumn)} = ?',
  [entryId],
);

/// Every category name by id: one read per hydration, not one per row.
Map<int, String> categoryNames(Database db) => {
  for (final row in db.select('select id, name from categories'))
    row['id'] as int: row['name'] as String,
};

/// Tag names by entry id, sorted, for the rows just read out of [linkTable].
/// Entries with no tags are simply absent, so a caller reads `?? const []`.
Map<int, List<String>> tagNames(
  Database db,
  String linkTable,
  String ownerColumn,
  List<int> entryIds,
) {
  final table = identifier(linkTable);
  final column = identifier(ownerColumn);
  final marks = List.filled(entryIds.length, '?').join(', ');
  final tags = <int, List<String>>{};
  for (final row in db.select(
    'select l.$column as id, t.name as name from $table l '
    'join tags t on t.id = l.tag_id '
    'where l.$column in ($marks) order by t.name',
    entryIds,
  )) {
    (tags[row['id'] as int] ??= []).add(row['name'] as String);
  }
  return tags;
}
