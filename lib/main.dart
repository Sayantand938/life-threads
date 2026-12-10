import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'application/app.dart';
import 'application/data/session_store_open.dart';
import 'application/data/sqlite_session_store.dart';
import 'application/widgets/store_failed_app.dart';

export 'application/app.dart';
export 'application/widgets/store_failed_app.dart';

/// Entry point: open the store, then paint the app — or, when the database
/// will not open, an explanation instead of a window that paints nothing.
Future<void> main() async {
  // Debug only: let Marionette drive this app over the VM service.
  // A release build takes the plain binding and never hears of it.
  if (kDebugMode) {
    MarionetteBinding.ensureInitialized();
  } else {
    WidgetsFlutterBinding.ensureInitialized();
  }
  final SqliteSessionStore sessions;
  try {
    sessions = await openSessionStore();
  } catch (error) {
    runApp(StoreFailedApp(error: error));
    return;
  }
  runApp(LifeThreadsApp(sessions: sessions));
}
