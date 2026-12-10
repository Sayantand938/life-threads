import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'sqlite_session_store.dart';

/// Opens `sessions.db` in the platform's app-support directory — the
/// GUI's one way in. Kept apart from [SqliteSessionStore] (which only
/// knows how to open a path it is given) so the headless CLI, which
/// runs on a plain Dart VM with no Flutter plugins, can share the
/// store without importing path_provider.
Future<SqliteSessionStore> openSessionStore() async {
  final dir = await getApplicationSupportDirectory();
  return SqliteSessionStore.file(p.join(dir.path, 'sessions.db'));
}
