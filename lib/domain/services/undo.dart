/// The last destructive action, held in memory only: enough for one `/undo`,
/// no history, and it dies with the process — chat is not persisted, so there
/// is nothing on disk to draw a history from.
class Undo {
  ({String what, String? Function() restore})? _last;

  bool get isEmpty => _last == null;

  /// Remembers [what] (`/rm "deep work"`) and how to put it back. The closure
  /// returns the clause the reply adds, or null when it refuses to run.
  void record(String what, String? Function() restore) =>
      _last = (what: what, restore: restore);

  /// The last action, cleared so the same one cannot be undone twice.
  ({String what, String? Function() restore})? take() {
    final last = _last;
    _last = null;
    return last;
  }
}
