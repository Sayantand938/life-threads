import 'package:sqlite3/sqlite3.dart';

/// Runs [body] as one transaction, so an entry and its tag links are written
/// together or not at all: a failure halfway cannot leave a row behind with
/// some of its labels missing.
///
/// shortcut: no nesting — calling it from inside a transaction throws
/// "cannot start a transaction within a transaction"; nothing nests today, and
/// `restore` does its own begin/commit instead.
void atomically(Database db, void Function() body) {
  db.execute('begin');
  try {
    body();
    db.execute('commit');
  } catch (_) {
    db.execute('rollback');
    rethrow;
  }
}
