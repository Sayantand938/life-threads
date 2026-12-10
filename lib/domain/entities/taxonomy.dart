/// The two kinds of label a session can carry: `#tag` and `@category`.
enum Taxonomy {
  tag('tags', '#', 'tags'),
  category('categories', '@', 'categories');

  const Taxonomy(this.table, this.sigil, this.plural);

  /// SQL table holding the labels; both are `(id, name)`.
  final String table;

  /// How the label is written in a message.
  final String sigil;

  final String plural;

  /// Strips either sigil, so `#focus`, `@focus` and `focus` all read the same.
  String bare(String word) => word.replaceFirst(RegExp('^[#@]'), '');
}

/// A tag or a category. The name is stored as typed and compared
/// case-insensitively.
class Label {
  const Label({required this.id, required this.name});

  final int id;
  final String name;
}
