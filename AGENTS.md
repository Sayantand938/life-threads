# AGENTS.md

Life Threads is a Flutter desktop/mobile chat app: each sidebar entry is a bot (Time Tracker, Finance Tracker, Todo List) that answers slash commands over one SQLite file.
Stack: Flutter 3.50 / Dart 3.14, `material_ui`, `google_fonts`, `sqlite3` (sync bindings), `path_provider`, `file_selector`. No state-management package: engines are plain Dart objects held by `ChatThread`.
Behaviour and rationale: `STATUS.md` (do not read it to find a file — use the table below).

## Layout

| Path | What lives there |
|---|---|
| `lib/main.dart` | opens the store, holds the chosen theme, paints the failure screen when the store will not open |
| `lib/life_threads.dart` | barrel — entry points and tests import only this |
| `lib/config/` | `app_config.dart`: every theme-independent literal (copy, `BotKind` + `AppConfig.bots`, spacing, icons, currency) |
| `lib/models/` | plain data: `bot`, `chat_message`, `chat_thread` (`say()` and the engine it holds), `reply_card`, `taxonomy`, `time_session`, `todo`, `transaction` |
| `lib/bots/` | `bot_engine.dart` scaffold, `args.dart` parsing, `bot_text.dart` formatting, `bot_registry.dart` wiring, `label_admin.dart` the `/tag` `/category` registry admin, `time_bot` / `finance_bot` / `todo_bot` |
| `lib/data/` | `session_store.dart` = open, schema, migrations, sessions, the shared label registry, settings, backup+restore; `finance_store.dart` = transactions; `todo_store.dart` = todos; `atomic.dart` = the one-transaction helper; `mark_links.dart` = tag-link + hydration; `undo.dart` = the in-memory last action; `backup_file.dart` = save/open dialogs |
| `lib/screens/` | `chat_screen.dart` (sidebar or drawer, the `/` shortcut, sending), `settings_screen.dart` (theme picker, export/import) |
| `lib/theme/` | `palette.dart` = the five `ThemePreset`s and `Palette.of(context)`; `app_theme.dart` = `ThemeData` from a preset |
| `lib/widgets/` | presentation only: `chat_panel.dart` composes header, list and composer; `reply_list_view.dart` draws a `ReplyList` |
| `test/` | 124 tests in 11 files; `bot_engine_test.dart` holds the all-bot command/handler parity test, `mark_links_test.dart` guards the SQL the data layer builds from a table/column name |
| `mockups/` | the static HTML + CSS design the UI follows; not shipped |

## Frozen invariants — a refactor moves code, never these

- Schema is additive-only: `user_version` tracks v0 → v1, everything since is `create table if not exists` on every open (`FinanceStore.createTables`, `TodoStore.createTables`).
- The `one_running` trigger makes a second running session impossible; `SessionStore.reopen` is the only place that may clear `end_at`, because the trigger guards inserts only.
- `/undo` is one level, in memory only (`lib/data/undo.dart`), and dies with the process.
- Chat messages are never persisted; only data `/list` can show is.
- User-visible strings are behaviour: reply wording, command names and the JSON `/list` emits may move, never change.
- Amounts are integer minor units (`transactions.amount`), instants are epoch ms displayed local, columns `snake_case`, Dart `camelCase`, `pragma foreign_keys = on` per connection.

## Shared code — use it, never write a fourth copy

- `lib/bots/args.dart`: `wordsOf`, `parseMarks` / `resolveMarks`, `filtersOf` / `matchesMarks`, `parseDay`, `parseAmount`, `undoLast`.
- `lib/bots/bot_text.dart`: clock, day, duration, money, and the `@category #tag` marks.
- `lib/bots/bot_engine.dart`: dispatch, `/help`, `suggest`, `normalize`, the `/clear` `/cls` conversation commands.
- `lib/bots/label_admin.dart`: `labelCommands` and `manageLabels` — the registry admin the bots share.
- `lib/data/mark_links.dart` (`linkTags`, `clearTags`, `tagNames`, `categoryNames`) and `lib/data/atomic.dart` (`atomically`): the tag-link/hydration idiom and one-transaction writes.

## Adding things

- **A bot:** subclass `BotEngine` (`lib/bots/bot_engine.dart`), declare `title`, `commands`, `handlers`; add a `BotKind` case and an `AppConfig.bots` entry; add one line to `lib/bots/bot_registry.dart`. The parity test in `test/bot_engine_test.dart` catches a command with no handler.
- **A store:** a class over the shared `Database` with a `static createTables(Database)` called from `SessionStore._migrate`, plus a `backupTables` entry in `lib/data/session_store.dart`.
- **A theme:** a `ThemePreset` in `lib/theme/palette.dart` with the tokens page, sidebar, surface, hover, active, line, text, muted, faint, accent, accent-hover, accent-soft, on-accent. Widgets read `Palette.of(context)`, never a literal colour.

## Checks — a change is not done until all three pass

```bash
flutter analyze              # clean
flutter test                 # 122+ tests
flutter build linux --debug
```

If this file and `STATUS.md` disagree, this file wins.
