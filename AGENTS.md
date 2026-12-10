# AGENTS.md

Life Threads is a Flutter desktop/mobile chat app: each sidebar entry is a bot (Time Tracker, Finance Tracker, Todo List) that answers slash commands over one SQLite file.
Stack: Flutter 3.50 / Dart 3.14, `material_ui`, `google_fonts`, `sqlite3` (sync bindings), `path_provider`, `file_selector`. No state-management package: engines are plain Dart objects held by `ChatThread`.
Behaviour and rationale: `STATUS.md` (do not read it to find a file — use the table below).

## Layout

Three layers, dependencies pointing inward only: `application → domain → core`.
Nothing in `core/` or `domain/` imports `application/`, Flutter, or SQLite (the
domain names a `ReplyIcon`; `AppIcons` in the application layer translates it).

| Path | What lives there |
|---|---|
| `lib/main.dart` | bootstrap only: opens the store, runs `LifeThreadsApp` or the failure screen |
| `bin/life_threads.dart` | headless CLI: same store/engines/AI over plain Dart (`dart run bin/life_threads.dart`, `--bot`, `--db`/`$LIFE_THREADS_DB`, `$NVIDIA_API_KEY` overrides the saved key; `--settings`/`--set` for the AI config, key masked, `--backup-export`/`--backup-import` for the backup JSON); defaults to the GUI's `sessions.db` |
| `lib/life_threads.dart` | barrel — entry points and tests import only this |
| `lib/core/` | pure Dart, imports nothing internal except itself: `config/app_config.dart` (every theme-independent literal: copy, spacing, currency — no icons, no entities), `formatting/bot_text.dart` |
| `lib/domain/entities/` | plain data: `bot`, `taxonomy`, `time_session`, `transaction`, `todo`, `reply_card`, `reply_list`, `reply_icon`, `chat_message` |
| `lib/domain/conversation/` | `chat_thread.dart` (`say()` and the engine it holds) |
| `lib/domain/bots/` | `bot_engine.dart` scaffold (+ `bot_command.dart`, `bot_reply.dart`), `bot_catalog.dart` (the sidebar bots), `bot_registry.dart` wiring, `label_admin.dart` the `/tag` `/category` registry admin, `time_bot` / `finance_bot` / `todo_bot`, `ai_bot` the AI Agent (plain words → a JSON plan the other three bots run; `@ai` prefix stripped here); `BotEngine.handleAsync` is its async path; `parsing/` = `command_words`, `marks`, `list_filters`, `day_range`, `amount`, `undo_reply` |
| `lib/domain/repositories/` | the store contracts: `session_store.dart` (`SessionStore`), `finance_store.dart`, `todo_store.dart` |
| `lib/domain/services/` | `undo.dart`: the in-memory one-level undo |
| `lib/application/app.dart` | `LifeThreadsApp`: holds the chosen theme |
| `lib/application/data/` | SQLite adapters implementing the contracts: `sqlite_session_store.dart` (sessions, settings; path-only — `session_store_open.dart` finds the GUI file via path_provider), `session_schema.dart` (additive schema + `one_running` trigger), `database_backup.dart` (backup/restore; `ai_*` settings never exported), `label_registry.dart` (the shared `#tag`/`@category` registry), `sqlite_finance_store.dart`, `sqlite_todo_store.dart`, `atomic.dart`, `mark_links.dart`, `backup_file.dart` (save/open dialogs), `openai_compatible_client.dart` (the AI Agent's HTTP client, `dart:io` only) |
| `lib/application/theme/` | `theme_preset.dart` = the ten `ThemePreset`s (five light/dark families) and `ThemeChoice` (family + `ThemeMode`), `palette.dart` = `Palette.of(context)`, `app_theme.dart` = `ThemeData` from a preset, `app_icons.dart` = every `IconData` |
| `lib/application/screens/` | `chat_screen.dart` (sidebar or drawer, the `/` shortcut, sending), `settings_screen.dart` (appearance mode picker, theme picker, export/import) |
| `lib/application/widgets/` | presentation only, one widget per file: `chat_panel.dart` composes header, list and composer; `reply_list_view.dart` draws a `ReplyList`; `store_failed_app.dart` is the could-not-open screen |
| `lib/application/breakpoints.dart` | `context.isNarrow`, the one sidebar-breakpoint check |
| `test/` | 153 tests in 13 files; `bot_engine_test.dart` holds the all-bot command/handler parity test, `mark_links_test.dart` guards the SQL the data layer builds from a table/column name, `ai_bot_test.dart` / `ai_client_test.dart` cover the AI Agent and its wire shape |
| `mockups/` | the static HTML + CSS design the UI follows; not shipped |

## Frozen invariants — a refactor moves code, never these

- Schema is additive-only: `user_version` tracks v0 → v1, everything since is `create table if not exists` on every open (`SqliteFinanceStore.createTables`, `SqliteTodoStore.createTables`, both called from `createSessionSchema` in `lib/application/data/session_schema.dart`).
- The `one_running` trigger makes a second running session impossible; `SqliteSessionStore.reopen` is the only place that may clear `end_at`, because the trigger guards inserts only.
- `/undo` is one level, in memory only (`lib/domain/services/undo.dart`), and dies with the process.
- Chat messages are never persisted; only data `/list` can show is.
- User-visible strings are behaviour: reply wording, command names and the JSON `/list` emits may move, never change.
- Amounts are integer minor units (`transactions.amount`), instants are epoch ms displayed local, columns `snake_case`, Dart `camelCase`, `pragma foreign_keys = on` per connection.

## Shared code — use it, never write a fourth copy

- `lib/domain/bots/parsing/`: `wordsOf` (`command_words.dart`), `parseMarks` / `resolveMarks` (`marks.dart`), `filtersOf` / `matchesMarks` (`list_filters.dart`), `parseDay` / `parseDays` (`day_range.dart`), `parseAmount` (`amount.dart`), `undoLast` (`undo_reply.dart`).
- `lib/core/formatting/bot_text.dart`: clock, day, duration, money, and the `@category #tag` marks.
- `lib/domain/bots/bot_engine.dart`: dispatch, `/help`, `suggest`, `normalize`, the `/clear` `/cls` conversation commands, `handleAsync` for bots that wait (the AI Agent).
- `lib/domain/bots/ai_bot.dart` + `lib/domain/services/ai_client.dart` + `lib/domain/entities/ai_config.dart`: the AI Agent over any OpenAI-compatible endpoint — the HTTP client itself is `lib/application/data/openai_compatible_client.dart`, wired in by `ChatScreen` through `engineFor`'s `aiClient`.
- `lib/domain/bots/label_admin.dart`: `labelCommands` and `manageLabels` — the registry admin the bots share.
- `lib/application/data/mark_links.dart` (`linkTags`, `clearTags`, `tagNames`, `categoryNames`) and `lib/application/data/atomic.dart` (`atomically`): the tag-link/hydration idiom and one-transaction writes.
- `lib/application/theme/app_icons.dart`: every `IconData`, including the `ReplyIcon` → glyph translation; `lib/application/breakpoints.dart`: `context.isNarrow`.

## Adding things

- **A bot:** subclass `BotEngine` (`lib/domain/bots/bot_engine.dart`), declare `title`, `commands`, `handlers`; add a `BotKind` case and a `BotCatalog.bots` entry; add one line to `lib/domain/bots/bot_registry.dart`. The parity test in `test/bot_engine_test.dart` catches a command with no handler.
- **A store:** an abstract contract in `lib/domain/repositories/`, a SQLite class implementing it in `lib/application/data/` with a `static createTables(Database)` called from `createSessionSchema` (`lib/application/data/session_schema.dart`), plus a `backupTables` entry in `lib/application/data/database_backup.dart`.
- **A theme:** a `ThemePreset` in `lib/application/theme/theme_preset.dart` with the tokens page, sidebar, surface, hover, active, line, text, muted, faint, accent, accent-hover, accent-soft, on-accent. Widgets read `Palette.of(context)`, never a literal colour.

## Checks — a change is not done until all three pass

```bash
flutter analyze              # clean
flutter test                 # 122+ tests
flutter build linux --debug
```

If this file and `STATUS.md` disagree, this file wins.
