/// One item on the todo list. [doneAt] is null while it is still open.
class Todo {
  const Todo({
    this.id,
    required this.text,
    required this.createdAt,
    this.doneAt,
    this.category,
    this.tags = const [],
  });

  /// Database row id; null for one that has not been stored.
  final int? id;
  final String text;
  final DateTime createdAt;
  final DateTime? doneAt;

  /// `@category` name, when the item has one.
  final String? category;

  /// `#tag` names, alphabetical.
  final List<String> tags;

  bool get isDone => doneAt != null;
}
