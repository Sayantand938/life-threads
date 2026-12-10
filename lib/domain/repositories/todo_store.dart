import '../entities/todo.dart';

/// The todo list, in the sessions' database so the labels are shared.
abstract class TodoStore {
  Todo add(
    String text,
    DateTime at, {
    int? categoryId,
    List<int> tagIds = const [],
  });

  /// Oldest first; [done] null lists open and finished alike.
  List<Todo> list({bool? done});

  Todo? find(int id);

  /// Replaces a task's text and marks; its state stays.
  void edit(
    int id,
    String text, {
    int? categoryId,
    List<int> tagIds = const [],
  });

  void complete(int id, DateTime at);

  /// Puts a finished task back on the open list.
  void reopen(int id);

  /// Writes a deleted task back as it was, under a new id.
  Todo restoreTask(
    String text,
    DateTime createdAt, {
    DateTime? doneAt,
    int? categoryId,
    List<int> tagIds = const [],
  });

  void remove(int id);
}
