import '../entities/taxonomy.dart';
import '../entities/time_session.dart';
import '../services/undo.dart';
import 'finance_store.dart';
import 'todo_store.dart';

/// The persistence the bots need: sessions, the shared label registry,
/// settings and the whole-database backup. The SQLite implementation lives in
/// the application layer (`SqliteSessionStore`); the domain only ever talks to
/// this contract, so business logic never imports a database driver.
///
/// Chat messages are not stored: nothing anyone types is written to disk.
abstract class SessionStore {
  /// The key the chosen theme is remembered under.
  static const themeKey = 'theme';

  /// The key the light/dark choice is remembered under: `system`, `light`
  /// or `dark`. Absent in installs from before modes existed.
  static const themeModeKey = 'theme_mode';

  /// Money movements, in the same database so the labels are shared.
  FinanceStore get finance;

  /// The todo list, likewise.
  TodoStore get todos;

  /// The last destructive action, shared by the three bots: one store, one
  /// `/undo`. In memory only, so it dies with the process.
  Undo get undo;

  void close();

  // Settings --------------------------------------------------------------

  /// One preference, or null when it was never set.
  String? setting(String key);

  void setSetting(String key, String value);

  // Backup ----------------------------------------------------------------

  /// The whole database as one JSON object, ids included, so a restore is a
  /// copy rather than a merge.
  String backup();

  /// Replaces every table with the rows in [json], all or nothing, and returns
  /// the row count per table. Throws [FormatException] when the payload is not
  /// a backup of this app, or comes from a newer version of it; nothing is
  /// touched in either case.
  Map<String, int> restore(String json);

  // Labels ----------------------------------------------------------------

  List<Label> labels(Taxonomy kind);

  Label? label(Taxonomy kind, String name);

  Label addLabel(Taxonomy kind, String name);

  void renameLabel(Taxonomy kind, int id, String name);

  void deleteLabel(Taxonomy kind, int id);

  /// How many entries carry this label — counted across all three entry
  /// tables so no thread is left out.
  int labelUse(Taxonomy kind, int id);

  // Sessions --------------------------------------------------------------

  TimeSession? running();

  TimeSession? lastFinished();

  TimeSession? find(int id);

  TimeSession start(
    String label,
    DateTime at, {
    int? categoryId,
    List<int> tagIds = const [],
  });

  /// Writes a deleted entry back with the times it had, under a new id.
  TimeSession restoreSession(
    String label,
    DateTime start,
    DateTime end, {
    int? categoryId,
    List<int> tagIds = const [],
  });

  void stop(int id, DateTime at);

  /// Clears an entry's end so it runs again, for undoing a `/stop`. False when
  /// a session already is running.
  bool reopen(int id);

  /// Replaces an entry's label and marks, leaving its times alone.
  void relabel(
    int id,
    String label, {
    int? categoryId,
    List<int> tagIds = const [],
  });

  /// Moves an entry's absolute start and/or end. The end is never cleared.
  void retime(int id, {DateTime? start, DateTime? end});

  void delete(int id);

  /// Every session that overlaps [from, to), with running ones measured to
  /// [now].
  List<TimeSession> overlapping(DateTime from, DateTime to, DateTime now);
}
