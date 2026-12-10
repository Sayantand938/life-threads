/// Barrel for the whole library surface: import this from entry points and
/// tests instead of reaching into individual files.
///
/// Layers, outermost first: `application/` (Flutter UI and SQLite adapters)
/// depends on `domain/` (entities, bot engines, store contracts), which
/// depends only on `core/` (pure-Dart config and formatting). Nothing in
/// `core/` or `domain/` imports `application/`.
library;

export 'application/app.dart';
export 'application/data/backup_file.dart';
export 'application/data/mark_links.dart';
export 'application/data/openai_compatible_client.dart';
export 'application/data/sqlite_finance_store.dart';
export 'application/data/sqlite_session_store.dart';
export 'application/data/sqlite_todo_store.dart';
export 'application/screens/chat_screen.dart';
export 'application/screens/settings_screen.dart';
export 'application/theme/app_theme.dart';
export 'application/theme/palette.dart';
export 'application/widgets/widgets.dart';
export 'core/config/app_config.dart';
export 'core/formatting/bot_text.dart';
export 'domain/bots/bots.dart';
export 'domain/entities/entities.dart';
export 'domain/repositories/repositories.dart';
export 'domain/services/ai_client.dart';
export 'domain/services/undo.dart';
