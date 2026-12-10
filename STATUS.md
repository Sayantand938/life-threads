# STATUS

**Life Threads** — a desktop/mobile chat app where each sidebar entry is a bot that
answers slash commands. Four bots are live: Time Tracker, Finance Tracker, Todo List
and the AI Agent, which turns plain words into the other three bots' commands.

Last updated: 2026-12-10

## What works

| Bot | Commands |
|---|---|
| Time Tracker Bot | `/start <label> [#tag] [@category]`, `/stop`, `/status`, `/cancel`, `/again <id>`, `/list [day\|from..to] [filters]`, `/edit <id> <label>` / `/edit <id> start\|end HH:MM [+1]`, `/rm <id>`, `/undo`, `/tag <list\|add\|rename\|delete>`, `/category <…>`, `/help` |
| Finance Tracker Bot | `/income <amount> <label> [@category] [#tag…]`, `/expense <amount> <label> [@category] [#tag…]`, `/list [day\|from..to] [filters]`, `/summary [week\|month]`, `/edit <id> [income\|expense] <amount> <label> […]`, `/rm <id>`, `/undo`, `/help` |
| Todo List Bot | `/add <task> [@category] [#tag…]`, `/list [open\|done\|all] [filters]`, `/edit <id> <task> […]`, `/done <id>`, `/undone <id>`, `/rm <id>`, `/undo`, `/help` |
| AI Agent Bot | plain words (no slash needed) → the other bots' commands, run and shown; `/help` answered locally |
| Any thread | `@ai <plain words>` — the same translation, replies land in this thread |
| Any thread | `/clear`, `/cls` — empties the conversation |

- **One session at a time.** `/start` while a session runs is refused and points at
  `/stop` or `/cancel`. The database enforces it too (trigger `one_running`), so no
  code path can create a second running row.
- **Tags (`#focus`) and one category (`@work`) per entry**, written inline. A name the
  registry has never seen is created on the spot, case-insensitively — `/start doing
  some work @abc #def` starts the timer and answers `— created #def, @abc`. `/tag add`
  and `/category add` still work; the registry is shared by all three bots, so a tag
  written in one thread is available in the others. Only the commands that *record*
  something create labels: a `/list` filter matches names, it never invents them, so a
  mistyped filter shows an empty day rather than growing the registry.
- **Labels are managed by id.** Sessions, transactions and todos point at the registry,
  so `/tag rename focus deep` renames it on every past entry at once. Deleting a label
  drops the link only: the entries keep their data. The usage count in `/tag list` and
  in the delete warning spans all three tables.
- **`/list` takes a day and a filter.** The day is `today`, `yesterday` or
  `YYYY-MM-DD` (an impossible date such as `2026-02-31` is rejected rather than rolled
  forward into March). The filter is any number of `#tag` / `@category` terms joined by
  `and` (default, all must match) or `or` (any). The line above the cards echoes the
  filter that produced it. A lone `#` or `@` names nothing, so it is dropped rather
  than read as a filter that matches no entry.
- **`/list` also takes a range.** `2026-12-01..07` and `2026-12-01..2026-12-07` both
  work (a bare day number is in the month the range starts in), each end validated like
  a single date. A list is one plate per day by design, so a range is **one reply per
  day**, each with its own total; a day with nothing to show is left out, and a range
  with nothing at all is one line. Half a range (`..2026-12-07`) is a parse error, and
  a range longer than 31 days is refused so a typo cannot fill the chat.
- **`/undo` puts back the last destructive action**, one level, in memory only: `/rm`
  (re-inserted, with a new id because the row is gone), `/edit` (the old label, marks or
  time) and `/stop` (the entry runs again). Nothing is recorded by a refused command, so
  `/undo` always refers to something that really happened. Undoing a `/stop` while a
  timer runs is refused — `one_running` guards inserts only, so `SessionStore.reopen`
  checks before clearing `end_at`. The undo lives on `SessionStore` (one per app) and
  dies with the process, because chat is not persisted.
- **`/again <id>` repeats a finished entry** with the same label and marks, starting
  now — it never backdates, and is refused under a running timer like `/start`.
  `/undone <id>` is `/done`'s mirror: `done_at` goes back to null and the task is open
  again.
- **A finished entry can be fixed or deleted, by the id `/list` prints on its card.**
  `/edit <id> deep focus #focus @work` replaces the label and its marks (a new name is
  created, as `/start` does; the times are untouched, so it works on the running entry
  too). `/edit <id> start 09:15` and `/edit <id> end 10:45` move a time — the date comes
  from the entry, so only the wall clock is typed, and `+1` puts it on the next day for
  an overnight span. An end at or before the start is refused. `/rm <id>` deletes a
  finished entry and names what it removed; the running one is left to `/stop` and
  `/cancel`, because deleting a timer the user may only be inspecting loses it silently.
  `SessionStore.retime` cannot clear `end_at` — the `one_running` trigger guards inserts
  only, so an update could otherwise leave two running rows.
  The other two bots follow the same shape from the ids their `/list` prints:
  `/edit <id> 45 dinner #food` fixes a money entry's amount and label, and an
  `income`/`expense` word in front changes the kind (a mis-typed expense that was really
  money in flips the day's net rather than only its wording); `/rm <id>` deletes it, and
  the day's totals follow. `/edit <id> water the garden #yard` rewrites a todo, leaving
  its open/done state to `/done`. A money edit keeps the entry's date, so correcting an
  amount never moves it to another day.
- **Money is stored in minor units** (`transactions.amount`, integer) and written
  plainly — `12`, `12.5`, `12.50` — so no total drifts and a bad amount is refused
  rather than guessed. The display symbol is `AppConfig.currency`. An amount over
  ₹10,000,000,000 is refused with the usage line: past that the ×100 into minor
  units overflows an integer and would wrap negative, and a number that long is a
  typo, not a payment.
- **A command that throws answers with one apology line** (`BotEngine.failureReply`)
  instead of a traceback, and the message the user typed stays in the composer's
  history rather than being swallowed. `ChatThread.say` catches it, so a handler
  bug is a bad reply and not a dead screen — the guard, not the fix.
- **`/list` for money** shows the day's entries with a net footer plus an
  In/Out summary line. **`/summary [week|month]`** adds the ledger up by category — the
  current week from Monday, or the current calendar month, both ending now — one card
  per category with its signed total and In/Out badges, a Net footer, and the range in
  the JSON. Money with no category is its own `—` row rather than hidden.
- **`/list` for todos** shows the open items as `#id` + task, so `/done 2` has an id to
  use; `done` and `all` widen the scope.
- **The AI Agent turns plain words into commands.** In its own thread any non-slash
  message goes to the configured model; in every other thread the same works by
  starting with `@ai`. The system prompt is built from the three bots' own `/help`
  text, the label registry as it stands and what timer is running, and the model
  must answer with a JSON plan (`{"commands":[{"bot","command"}], "reply"}`): a
  code fence is unwrapped, command lines in plain text are still rescued (the bot
  is inferred only when the command name belongs to a single bot — `/list`, `/edit`,
  `/rm` and `/undo` are never guessed at), and at most ten commands run per
  message. The prompt also pins the behaviours the live runs exposed: act
  directly on a named id (no preamble `/list`), emit each command once under
  one bot (`/undo` is one shared action), and write `reply` as already done. The run is shown before it happens (`AI → /expense …`), then the
  destination bot's own replies, then the model's closing words. `/help` in the
  AI thread is answered locally and costs no call.
- **Settings → AI Agent holds the whole configuration**: an enable switch, provider
  presets (OpenAI, OpenRouter, Groq, DeepSeek, Ollama, LM Studio, NVIDIA's hosted
  NIM catalog at `integrate.api.nvidia.com` with its Nemotron Super VL model, and
  a local NVIDIA NIM on port 8000 — a preset only fills the fields; the local ones
  leave the model alone), base URL, model, an obscured API key with show/hide,
  temperature, timeout in seconds and a standing extra instruction appended to the
  prompt. Everything saves to the settings table under `ai_*` keys as it changes,
  and Test connection checks the endpoint with `GET /models`. A loopback or
  `.local` endpoint needs no key. The key is device-local: backup exports leave
  every `ai_` row out, so a shared backup file never carries it.
- **The wire is OpenAI-compatible chat completions over `dart:io`** — no HTTP
  package. One provider quirk rides along: NVIDIA's Nemotron Super VL preset
  model sends `chat_template_kwargs: {enable_thinking: false}` (as NVIDIA's own
  example does) so its reasoning trace cannot eat the token budget before the
  JSON plan. Requests go out as explicit UTF-8 bytes with a Content-Length: the
  string form of `HttpClientRequest.write` encodes latin1 and throws on the
  first em dash in the system prompt (with the payload in the error's text), and
  a chunked upload can be answered before it finishes. Failures reach the user as
  one sentence — a provider's own error wording where there is one — and never
  as a raw exception, whose printed form can carry the request it was holding.
- **Sessions persist** in SQLite; chat messages do not, by design. Nothing anyone types
  is written to disk. `/clear` therefore loses nothing but the visible conversation.
- **Headless CLI (`bin/life_threads.dart`, plain Dart — no Flutter)**: one-shot
  messages or a stdin loop against the same store and engines
  (`--bot ai|time|finance|todo`, `@ai` routing included), plus the GUI-only
  surfaces as flags: `--settings` shows the AI Agent config with the key
  masked, `--set key=value` edits it (enabled, base-url, model, api-key,
  temperature, timeout, extra-instruction), and `--backup-export`/
  `--backup-import` write/read the same backup JSON (the `ai_*` rows never
  travel, in either mode). The database defaults to the GUI's `sessions.db`
  (XDG/Library/AppData by hand, so no path_provider), `--db`/`LIFE_THREADS_DB`
  overrides it, and `NVIDIA_API_KEY` overrides the key saved in Settings for
  scripts/CI. That is why the domain spells its own `VoidCallback` and
  `SqliteSessionStore` only opens paths it is given.
- **Midnight-spanning sessions** are stored as one row with absolute start/end. `/list`
  clips each row to the day and marks it `~`, so a 23:00→01:30 session counts 1h on
  both days and the totals add up. `/stop` reports the whole span plus the split.
- **Replies carry real icons**, not emoji glyphs: the bot passes an `IconData` in
  `BotReply` and the bubble draws it in a chip beside the text.
- **The shell follows the design in `mockups/`** (`index.html`, `settings.html` and
  their two stylesheets): no app bar, a floating pill header over the conversation, a
  round settings button in the pane's corner, a brand row above the bot list, and one
  accent per theme. The window is a 300dp sidebar beside the pane; below 760dp the
  sidebar becomes a slide-over drawer behind a menu button and closes on a pick, so
  the conversation gets the whole width.
- **The conversation and the composer share one column.** `ComposerColumn` owns the
  gutter, the 820dp max width and the centring; the message list, the suggestion menu
  and the composer are all built inside it, so a bot card's left edge and a sent
  bubble's right edge land exactly on the input box's edges. The scroll view itself
  stays full width, which keeps its scrollbar on the pane's edge. The composer floats
  over the list as the header does (glass, shadow), and the list measures its height
  after each frame, so the newest message always rests above it however many lines the
  field has grown to. Backdrop fades under the header and the composer keep a
  scrolling message from running into them, and take no taps.
- **A narrow window tightens instead of shrinking**: 12dp side gutters, a menu button
  beside the header pill (which ends in an ellipsis rather than reaching the settings
  button), and a 16dp field so a mobile web view does not zoom on focus. The body shrinks with
  the keyboard, so the composer rides above it.
- **Bot replies are cards**: surface plate, hairline border, icon chip.
- **`/list` answers with stacked row cards on the day's plate, never a column grid.**
  The date is the message's own header and the day's total closes the plate under a
  rule, so one day stays one message. Inside, each entry is a `ReplyCard` on its own
  lighter card — title wrapping on the left, figure (duration, amount, or `open` /
  `done`) pinned top-right on tabular digits, and under the title a `Wrap` of badges: the
  clock range, an `@category` pill on the accent wash and outlined `#tag` pills.
  Nothing is ellipsised and nothing needs a sideways scroller, at any width.
  - Why not a table: five columns need ~510dp, and a `Table` cannot shrink below its
    columns, so on a phone the two label columns fell off the edge behind a sideways
    scroller — the columns you read least were the ones you had to swipe for. A card
    wraps instead, needs no scroller at any width, and shows every column at once.
  - The same layout is used on a phone and on a 1280dp monitor: there is no second
    renderer to keep in step, and one widget test covers what the bot sends.
  - `BotText` still formats the values (clock, duration, money, marks); the widget only
    lays them out. There is no string-list renderer left to drift from the widget.
- **Every `/list` copies as JSON.** A copy button on the day's header puts the list on
  the clipboard as indented JSON — `bot`, `date`, `summary` (minutes, income/expense, a
  count) and one object per entry with its unformatted fields (`minutes`, `amount_minor`,
  timestamps, `tags`) — built from `ReplyCard.data`, so a model reads numbers instead of
  parsing the picture. The icon turns into a check for a moment afterwards.
- **Cards take more of a narrow window** below `AppConfig.sidebarBreakpoint` (0.92 of the
  width instead of 0.76) so a title and its figure both fit on one line.

### Keyboard and suggestions

- **`/` focuses the composer** from anywhere in the window and pre-fills the slash, with
  the caret after it. It is a window-level `HardwareKeyboard` handler, so it works even
  when nothing at all has focus — a widget-level handler never sees the key in that
  case. While the caret is already in the field the shortcut stands down and `/` is
  just a character — and so it does while another route (Settings, the replace dialog)
  is on top, which owns the keyboard until it closes.
- **Typing `/` lists the commands** above the composer, narrowing as the word grows and
  disappearing once the command name is complete or arguments start. Picking one
  completes the text (`/tag` → `/tag `) instead of sending it. The list is
  manifest-driven, so a new bot gets it without any UI work, and the conversation's own
  `/clear` and `/cls` appear in it too.
- Tap-only: no ↑ / ↓ / Enter navigation yet.

### Settings, themes and backup

- **Ten themes, five families** — Paper/Ink, Slate/Midnight, Sage/Grove, Rose/Berry
  and Sky/Ocean, each family a light variant and its dark counterpart. A
  `ThemePreset` names its tokens exactly as the design does — page, sidebar, surface,
  hover, active, line, text, muted, faint, accent, accent-hover, accent-soft, on-accent
  — and `Palette` (a `ThemeExtension`) exposes them plus the few derived tones the
  message bubbles need. Widgets read `Palette.of(context)`, so nothing mixes a colour
  by hand. Choosing one repaints every window at the same moment.
- **Appearance mode: System, Light or Dark.** The choice is a `ThemeChoice` — a
  family plus a `ThemeMode` — handed to `MaterialApp` as its light and dark themes,
  so System follows the OS (live, mid-session) within the family. The mode picker
  flips within the family (Dark under Sage paints Grove); picking a theme row pins
  the mode to that row's brightness.
- **The choice is remembered** in the `settings` table of the same SQLite file, under
  the keys `theme` and `theme_mode`. An unknown or missing preset falls back to
  Paper, so an old or hand-edited row cannot leave the app unthemed; a stored preset
  with no stored mode (every install before modes existed) pins that preset's own
  brightness, and nothing stored at all defaults to System within Paper.
- **Backup is one JSON file.** `SessionStore.backup()` dumps every table the app owns —
  ids included — as `{app, version, exportedAt, tables}`; `restore()` replaces them all
  inside one transaction. A restore is a copy, not a merge: labels, entries and the
  theme come back pointing at the same rows.
- **A restore is validated before it deletes anything.** The payload must name the app,
  and every row's column names are checked against the real schema first, so a
  hand-edited file cannot inject SQL. A row that breaks a constraint (a zero amount, a
  second running session) rolls the whole import back and the old data stays. A payload
  whose `version` is newer than this app's is refused outright: a partial restore of
  columns this build has never seen is worse than none.
- **An entry and its labels are written in one transaction** (`lib/application/data/atomic.dart`),
  so a refused tag id leaves no entry behind rather than a row that lost some of its
  labels. Same helper for sessions, transactions and todos.
- **A database that will not open says so.** `main.dart` catches the failure and paints
  the reason instead of a blank window — nothing in the app works without that file.
- **Export asks where to save** (`file_selector`). On a platform with no save dialog
  (Android) the file goes to the app's documents folder and the path is reported;
  import always uses the open dialog. Both report the outcome in a snackbar, and
  replacing the data asks for confirmation first.

## Stack

Flutter 3.50 / Dart 3.14 · `material_ui` · `google_fonts` (JetBrains Mono) ·
`sqlite3` 3.9 (sync bindings, SQLite bundled through build hooks) · `path_provider` ·
`file_selector` (backup save/open dialogs).

Debug builds additionally install the Marionette binding under `kDebugMode`
(`marionette_flutter` 0.7.0, pinned to the MCP server version in use), so the
running app can be driven over the VM service; release builds take the plain
binding and never hear of it.

No storage or state-management package: engines are plain Dart objects held by
`ChatThread`, which `ChatScreen` builds once in `initState`.

## Bot scaffold

Every bot subclasses `BotEngine` (`lib/domain/bots/bot_engine.dart`), which owns command
parsing, dispatch, `/help`, the suggestions and the fallbacks. A bot only declares:

- `title` — the `/help` header
- `commands` — the manifest (`BotCommand(name, usage, help)`), which *is* the help text,
  the dispatch table and the suggestion list
- `handlers` — one function per command, keyed by name, returning `BotReply`s
  (`help` is built in, so it is not in the map)

`BotEngine.conversationCommands` (`/clear`, `/cls`) is appended to every bot's manifest
so help and suggestions stay complete; `ChatThread.say` is what actually runs them,
before the engine sees the message.

`BotEngine.normalize` is the single definition of what the typed text means: it drops
the whitespace some people put after the slash, so `/ stop` and `/stop` are one
command. Dispatch, the suggestions and `ChatThread.leadingCommand` all read it, so the
hint list cannot drift from what the bot actually answers.

`test/bot_engine_test.dart` holds a fake bot written purely against the scaffold, plus a
parity test over all three real bots: every advertised command has a handler, every
handler has a command, and `/help` documents both.

**To add a bot:** subclass `BotEngine`, add a `BotKind`, an `AppConfig.bots` entry, and
one line in `lib/domain/bots/bot_registry.dart`. Shared parsing lives in `BotArgs`
(`lib/domain/bots/parsing/`): `wordsOf`, `parseMarks`, `resolveMarks`, `filtersOf`,
`matchesMarks`, `parseDay`, `parseAmount`. Shared formatting lives in `BotText`
(`lib/core/formatting/bot_text.dart`): clock/day/duration/money and marks.

## Layout

| Path | Role |
|---|---|
| `lib/main.dart` | opens the session store, holds the chosen theme, hands both to the app; paints the failure screen when the store will not open |
| `lib/life_threads.dart` | barrel — entry points and tests import only this |
| `lib/core/config/app_config.dart` | every theme-independent literal: copy, bots (`BotKind`), spacing, shapes, icons, currency, settings copy |
| `lib/application/theme/palette.dart` | the ten `ThemePreset`s (in `theme_preset.dart`, with `ThemeChoice`) and the `Palette` extension every widget reads its colours from |
| `lib/application/theme/app_theme.dart` | `ThemeData` from a preset: fonts, colour scheme, scrollbars, the palette extension |
| `lib/domain/entities/bot.dart` | bot identity + `kind`, no behaviour |
| `lib/domain/entities/chat_message.dart` | one bubble: text, side (`fromMe`), optional `icon` |
| `lib/domain/conversation/chat_thread.dart` | one conversation: bot, optional engine, `say()` and the clear commands |
| `lib/domain/entities/time_session.dart` | `{id, label, start, end, category, tags}` |
| `lib/domain/entities/transaction.dart` | `TransactionKind` and `{id, kind, amount, label, at, category, tags}` |
| `lib/domain/entities/todo.dart` | `{id, text, createdAt, doneAt, category, tags}` |
| `lib/domain/entities/taxonomy.dart` | `Taxonomy.tag` / `.category` and the `Label` they share |
| `lib/domain/entities/reply_card.dart` | `ReplyCard` (title, figure, muted meta) and the `ReplyList` a bot sends |
| `lib/domain/bots/bot_engine.dart` | scaffold: `BotCommand`, `BotReply`, `BotHandler`, dispatch, help, `suggest`, conversation commands |
| `lib/domain/bots/parsing/` | argument parsing both bots share: words, marks, label resolution, `/list` filters, day and range, amount |
| `lib/core/formatting/bot_text.dart` | clock/day/duration/money formatting and the `@category #tag` marks |
| `lib/domain/bots/bot_registry.dart` | sidebar `BotKind` → engine, the one wiring point |
| `lib/domain/bots/time_bot.dart` | Time Tracker commands, midnight notes |
| `lib/domain/bots/label_admin.dart` | `/tag` and `/category`: the registry admin all three bots share |
| `lib/domain/bots/finance_bot.dart` | income/expense entries and the day ledger |
| `lib/domain/bots/todo_bot.dart` | add/list/done/rm over the todo table |
| `lib/domain/bots/ai_bot.dart` | the AI Agent: plain words → JSON plan → the three bots run it (`@ai` stripping lives here too) |
| `lib/domain/entities/ai_config.dart` | endpoint/key/model/temperature/timeout, the `ai_*` settings keys, what "usable" means |
| `lib/domain/services/ai_client.dart` | the endpoint contract the agent talks over (`complete`, `listModels`, `AiException`) |
| `lib/application/data/openai_compatible_client.dart` | the OpenAI-compatible `dart:io` client behind that contract |
| `lib/application/widgets/settings_ai_section.dart` | Settings → AI Agent: presets, fields, connection test |
| `lib/application/data/sqlite_session_store.dart` | SQLite: schema, migrations, sessions, the label registry, settings, the backup/restore pair |
| `lib/application/data/sqlite_finance_store.dart` | `transactions` + `transaction_tags` |
| `lib/application/data/sqlite_todo_store.dart` | `todos` + `todo_tags` |
| `lib/application/data/backup_file.dart` | save/open dialogs for a backup, and the no-dialog fallback |
| `lib/application/data/atomic.dart` | the one-transaction helper the three stores write entries through |
| `lib/domain/services/undo.dart` | the last destructive action in memory, for `/undo` |
| `lib/application/data/mark_links.dart` | the tag-link writes and the hydration reads the three stores share |
| `lib/application/screens/chat_screen.dart` | sidebar or drawer / panel wiring, the `/` shortcut, picking a suggestion, sending, opening settings |
| `lib/application/screens/settings_screen.dart` | the theme picker and the export/import buttons |
| `lib/application/widgets/chat_panel.dart` | floating header, menu and settings buttons, backdrop fades, message list, suggestion overlay, composer |
| `lib/application/widgets/composer_column.dart` | the gutter, max width and centring the messages and the composer share |
| `lib/application/widgets/command_palette.dart` | the suggestion rows |
| `lib/application/widgets/message_bubble.dart` | mine is a tailed bubble; a bot's is a card with its icon in a chip, both vertically centred |
| `lib/application/widgets/reply_list_view.dart` | draws a `ReplyList`: one sheet of flat rows under inset hairlines, the total in a tinted footer band |
| `lib/application/widgets/message_composer.dart` | the field and send button (owns the focus node), vertically centred |
| `lib/application/widgets/thread_sidebar.dart` | brand row, section label, bot rows; docked wide, in the drawer narrow |
| `lib/application/widgets/glass_surface.dart` | the blurred, hairlined, shadowed plate the floating chrome sits on |
| `lib/application/widgets/bot_avatar.dart`, `empty_thread_state.dart` | small presentation pieces |
| `mockups/` | the design the UI follows — static HTML + CSS, not shipped |
| `test/*` | 153 tests across 13 files |

Test files: `time_bot_test.dart` (commands, labels, filters, ranges, midnight split,
`/again`, edit/rm, undo, icons), `finance_bot_test.dart` (amounts, labels, day ledger,
ranges, `/summary`, filters, edit/rm, undo), `todo_bot_test.dart`
(add/list/edit/done/undone/rm, undo, scopes, filters), `bot_engine_test.dart` (scaffold,
suggestions, parity, `BotText`, `ChatThread.say` and `/clear`), `session_store_test.dart`
(persistence, trigger, migration, labels across tables, chat-not-stored),
`settings_test.dart` (the ten themes and their families, the modes, the persisted choice, backup round trips and
refusals, the settings screen), `composer_shortcut_test.dart` (shortcut, palette),
`time_bot_chat_test.dart` and `widget_test.dart` (the UI paths), and
`mark_links_test.dart` (the SQL the data layer builds from a table and column name),
`ai_bot_test.dart` (translation plans, `@ai` routing, config persistence, the key
staying out of backups, the settings fields) and `ai_client_test.dart` (the wire
shape against a loopback server: auth header, Content-Length, UTF-8 bytes,
provider error wording).

## Database

`sessions.db`, opened by `SessionStore.open()` under the platform app-support
directory (`path_provider`). Created and migrated on first run; `user_version` tracks
the v0 → v1 schema, and tables added since are `create table if not exists` in
`FinanceStore.createTables` / `TodoStore.createTables`, which run on every open.

```sql
create table sessions (
  id integer primary key autoincrement,
  label text not null,
  start_at integer not null,           -- ms since epoch
  end_at integer,                      -- null while running
  category_id integer references categories(id) on delete set null
);
create table tags       (id integer primary key autoincrement, name text not null unique collate nocase);
create table categories (id integer primary key autoincrement, name text not null unique collate nocase);
create table session_tags (
  session_id integer not null references sessions(id) on delete cascade,
  tag_id     integer not null references tags(id)     on delete cascade,
  primary key (session_id, tag_id)
);

create table transactions (
  id integer primary key autoincrement,
  kind text not null check (kind in ('income', 'expense')),
  amount integer not null check (amount > 0),   -- minor units
  label text not null,
  at integer not null,                          -- ms since epoch
  category_id integer references categories(id) on delete set null
);
create table transaction_tags (
  transaction_id integer not null references transactions(id) on delete cascade,
  tag_id         integer not null references tags(id)         on delete cascade,
  primary key (transaction_id, tag_id)
);

create table todos (
  id integer primary key autoincrement,
  text text not null,
  created_at integer not null,
  done_at integer,                              -- null while open
  category_id integer references categories(id) on delete set null
);
create table todo_tags (
  todo_id integer not null references todos(id) on delete cascade,
  tag_id  integer not null references tags(id)  on delete cascade,
  primary key (todo_id, tag_id)
);

create table settings (
  key   text primary key,      -- 'theme', 'theme_mode', 'ai_*' (excluded from backups)
  value text not null
);
```

`settings` is created on every open like the money and todo tables, so it needs no
schema version. A backup is those eight tables plus `settings` as JSON, ids and all
(minus the `ai_*` settings rows — the AI endpoint and key are this device's own);
a
restore deletes them in reverse dependency order and inserts them in
`SessionStore.backupTables` order, so a foreign key always has its row.

Instants are epoch ms and displayed in local time, so nothing depends on the device
zone changing. `pragma foreign_keys = on` is set per connection, which is what makes
the cascades real. Column names are `snake_case`, Dart stays `camelCase`.

## Checks

```bash
flutter analyze               # clean
flutter test                  # 153/153 pass
flutter build linux --debug   # builds with file_selector; libsqlite3.so ships in the bundle
```

The build passes, and the app window has been driven end-to-end with Marionette
(Dart MCP alongside for analysis and runtime errors): Settings → AI Agent pointed
at a local stub endpoint, a plain-words expense recorded through the AI thread,
an `@ai` todo added from the Todo thread, and the configuration still there after
a hot restart — all against an isolated database, so no real data was touched.
That drive is also what caught the latin1 request-encoding failure above.

The tree is clean and every feature above is committed on `main`: `bc980d7` is the
scaffold, and the nine commits after it add the three bots over one SQLite file, CI,
the redesign, the stacked list cards, `/undo` with `/again` and list ranges, and this
refactor. The map an agent needs before its first grep is `AGENTS.md`, not this file.

## Not verified

- The GUI was driven with Marionette against a local OpenAI-compatible stub
  endpoint, not a real provider: no live OpenAI or NVIDIA NIM call has been made
  from this machine, so provider-side quirks (model naming, content-part shapes)
  rest on the client tests against a loopback server speaking the same shape.
  Restarting the app after `/start` should restore the running session; verified
  at the `SessionStore` level, not through the UI (the AI settings were checked
  across a hot restart, which is not a process restart).
- The send button's vertical centring was changed by inspection (the composer row is
  centred rather than bottom-aligned); no screenshot or golden test confirms it.
- Android and Windows builds were not run (`sqlite3` bundles SQLite via build hooks;
  Linux is the only target proven so far).
- The v0 → v1 migration is tested against a hand-built old file, not against a database
  this app actually created before tags existed. The transactions/todos tables are
  created additively on every open, so they need no migration test.
- The `/` shortcut and the suggestion list are verified with simulated key events and
  taps in widget tests, not on a physical desktop keyboard.
- The redesigned screens were checked with throwaway golden renders (chat empty, the
  command menu, a conversation, settings, and a 420dp window) that were then deleted. In
  the test environment `google_fonts` cannot fetch JetBrains Mono and icons render as
  boxes, so those renders prove layout and colour, not type. No golden test is
  committed, so nothing guards the layout against a styling regression.
- The card layout was checked with throwaway goldens (Paper and Midnight, 380dp and
  1000dp) that were then deleted; no golden test is committed. Widget tests cover the
  three bots' cards at 800dp, a phone at 360dp (fits, no `Table`, no scroll view, the
  meta line intact) and a 1280dp window (same cards). Nothing has been run on a device.
- The `file_selector` save and open dialogs were not exercised: the build links them and
  the fallback path is coded, but no backup has been exported or imported through the
  GUI on Linux or Android.

## Next

- Keyboard navigation in the suggestion list (↑ ↓ Enter) instead of tap only.
- A scheduled backup, and a one-tap restore of the newest file.
- `/summary` for time, grouping by label and category (money proved the shape first).
- One merged plate for a multi-day `/list` range, if the reply-per-day gets noisy
  enough to redesign `reply_list_view.dart`.
