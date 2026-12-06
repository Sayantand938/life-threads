# Commands plan

Written 2026-12-06, against `f6aaa9b` plus the uncommitted edit/delete work
(`/edit` and `/rm` on all three bots). This is the next round of commands, in the
order they should ship. Each phase stands alone: tests and `flutter analyze` green
at the end of it, `STATUS.md` updated, no phase depends on a later one.

Why so few: every bot already answers the command its job needs. What is missing is
the safety net around destructive actions (`/undo`) and the two obvious asymmetries
(`/done` has no counterpart, a repeated task has to be re-typed). Everything
below is that, plus reading back a week of data.

## Constraints every phase respects

- **Manifest is the only source of truth.** A command is one `BotCommand` in
  `lib/bots/*.dart` plus one handler; `/help`, the suggestion list and the parity
  test (`test/bot_engine_test.dart`) follow at no cost. A handler without a command
  fails the suite.
- **No schema bump.** Every new write goes through the existing tables; new queries
  only. Nothing here changes `user_version`, so an old `sessions.db` opens as it is.
- **Money stays integer minor units**, times stay absolute epoch ms, labels point at
  the shared registry by id.
- **Multi-row writes go through `atomically`** (`lib/data/atomic.dart`): one
  transaction, so a refused tag id leaves no half-written entry.
- **A destructive command names what it removed**, and its reply is the only record
  (chat is not persisted).
- **Each phase ends with:** `dart format lib test`, `flutter analyze`,
  `flutter test`, and the command table plus test counts in `STATUS.md`.

---

## Phase 1: The two asymmetries (small, no new storage)

### 1.1 `/undone <id>` — Todo

`/done` sets `done_at` and nothing takes it back. `TodoStore.complete` exists
(`lib/data/todo_store.dart`), so this is its mirror:

- `void reopen(int id)` → `update todos set done_at = null where id = ?`.
- `/undone <id>` in `lib/bots/todo_bot.dart`: resolve through `_byId`, refuse an
  unknown id the way `/done` does, refuse a task that is already open the way
  `/done` refuses one already done, and answer `#3 "water the plants" is open again.`
- Icon: `AppConfig.addIcon` (or a `reopenIcon` if the chip should read differently).
- Test in `test/todo_bot_test.dart`: done → undone → the open list has it again;
  `/undone` on an open task says so and does not throw; unknown id.

### 1.2 `/again <id>` — Time

The common real action is repeating an entry: same label, same marks, new start.
`SessionStore.find` and `start` already exist; nothing new is stored.

- `/again <id>` in `lib/bots/time_bot.dart`: `find(id)` → refuse if missing; refuse
  if a session is already running, pointing at `/stop` (same wording as `_start`'s
  `_alreadyRunning`); otherwise `start(label, now, categoryId:, tagIds:)`.
- Names come back on the model but the store wants ids: resolve with
  `_store.label(Taxonomy.category, name)` / `label(Taxonomy.tag, name)`, which is the
  same lookup `resolveMarks` does. Do **not** add a store method for this.
- Start time is `now`, never the old entry's time — `/again` repeats the task, it
  does not backdate. Say so in the reply: `Started "deep work" @work #focus again.`
- Test: an entry with a category and two tags, `/again`, assert the running session
  carries the same label and marks and a new id; `/again` while running is refused;
  `/again 9` says `No session "9"`.

---

## Phase 2: `/undo` — the safety net

One level, the last destructive action only, in memory. No table, no history.

### 2.1 The shape

`lib/data/undo.dart`:

```dart
class Undo {
  ({String what, void Function() restore})? _last;
  bool get isEmpty => _last == null;
  String get what => _last?.what ?? '';
  void record(String what, void Function() restore) => _last = (what: what, restore: restore);
  ({String what}) take() { /* clears and returns */ }
}
```

- One instance per app, not per thread: the engines share one `SessionStore`, and
  the chat UI is sequential. Hold it as `late final undo = Undo()` on
  `SessionStore` (it is already the shared handle every bot gets).
- The closure captures whatever is needed; nothing is serialised.

### 2.2 What records an undo

| Command | Recorded | Restore does |
|---|---|---|
| `/rm <id>` (all three bots) | the whole entry, before deleting | re-insert it |
| `/edit …` (all three) | the previous entity, from the `find` the handler already does | write the old fields back |
| `/stop` | the end it removed | clear `end_at` again — **only if nothing runs** |

- Re-inserting cannot keep the id (the row is gone): `sessions`,
  `transactions` and `todos` all use `autoincrement`. The undo reply must name the
  **new** id, and say so in one clause: `Brought back "deep work" as #7.`
- New store methods, one transaction each, no schema change:
  - `SessionStore.restore(label, start, end, {categoryId, tagIds})` — needs both
    timestamps, so it cannot reuse `start()`.
  - `FinanceStore.add` already takes kind, amount, label and `at` — use it as is.
  - `TodoStore.restore(text, createdAt, {doneAt, categoryId, tagIds})` — `add` sets
    `created_at = now` and leaves `done_at` null, which would bring a finished task
    back open.
- Undoing a `/stop` needs `end_at` cleared, which `retime` deliberately cannot do:
  add `SessionStore.reopen(int id)` that returns false when `running() != null` and
  the handler turns that into `Something is running — /stop it first.` The
  `one_running` trigger guards inserts only, so this check is the guard.
- `/edit` undo passes names back through the same `label()` lookup as `/again`.

### 2.3 The command

- `/undo` on all three bots, in `commands`, one handler line, help note extended.
  Reply: `Undid /rm "deep work" — back as #7.` or `Nothing to undo.`
- Nothing is recorded by a failed command: record **after** the write succeeds, so a
  refused `/edit` cannot be "undone" into corrupting the next one.
- Tests: each bot `rm → undo` restores the entry with its marks; `edit → undo`
  restores the old label; a second `/undo` says `Nothing to undo`; `/undo` of a stop
  is refused while a session runs; failing command leaves the previous undo intact.

Explicitly out of scope: multi-level history, undoing across app restarts (chat is
not persisted; undo dies with the process, and the copy says "the last action",
not "your history").

---

## Phase 3: `/summary [week|month]` — money

The point of the ledger is reading it back, and `/list` only does one day.

- `FinanceStore.totals(from, to)` → rows of `{category, kind, minor}` via
  `select coalesce(c.name, '—') … group by c.name, kind`, next to `between`
  (`lib/data/finance_store.dart`).
- `/summary [week|month]` in `lib/bots/finance_bot.dart`, default `week`. Week is
  the current one starting Monday; month is the current calendar month. Both end at
  `now`, so today's entries count.
- Render as a `ReplyList` on the existing card renderer: one card per category with
  `figure` = signed total and `meta` = in/out, footer = `Net`, exactly the shape
  `_list` already sends — no new widget, no new JSON contract beyond `bot`, `range`,
  `summary`, `entries`.
- Unmatched categories are one `—` row, not hidden: money that belongs nowhere is
  the row worth seeing.
- Test: two categories and an uncategorised entry, week totals; a month that starts
  before the first entry; `summary` with no data says `Nothing recorded this week.`;
  JSON carries the same numbers as the cards.
- Time gets the same command only after money proves the shape (`/summary` there
  groups by label and category and needs an empty-label bucket).

---

## Phase 4: `/list <from>..<to>` — ranges

Cheap in the bots, not cheap in the renderer: the plate is one message per date
group by design, so a range is **one reply per day**, not one merged plate.

- `parseDay` (`lib/bots/args.dart`) gains a range case: `2026-12-01..07` and
  `2026-12-01..2026-12-07`, each endpoint validated the way a single date already is
  (an impossible date is refused, not rolled forward). Half a range
  (`..2026-12-07`) is a parse error with the existing usage line.
- `_list` in time and finance loops the days, clipping to each day as it already
  does for an overnight session; the existing per-day total and footer stay per day.
- Guard the loop: a range longer than 31 days is refused with one line, or the chat
  fills with replies.
- Do **not** make the renderer merge several days into one plate in this phase. That
  is a redesign of `lib/widgets/reply_list_view.dart` (several groups, one header,
  one scrollable list) and deserves its own plan.

---

## Suggested order and size

| Phase | New code | Risk |
|---|---|---|
| 1.1 `/undone` | ~25 lines + 1 test | none: one column |
| 1.2 `/again` | ~35 lines + 2 tests | low: reuses `start`, one refusal to get right |
| 2 `/undo` | ~150 lines across 7 files + 8 tests | medium: restore paths per store, the stop guard |
| 3 `/summary` | ~90 lines + 3 tests | low: read-only, existing card shape |
| 4 range `/list` | ~70 lines + 3 tests | low, once the reply-per-day decision is accepted |

Phase 1 can ship today. Phase 2 is the one users feel; do it before `/summary`.

## Not in this plan, on purpose

- `/delete`, `/update`, `/modify` — `rm` and `edit` are already those words.
- Due dates, reminders, budgets, recurring entries — each is a schema and a
  notification story the app has nowhere to run (no background service, no stored
  chat).
- Multiple running timers, account balances, transfers — they fight "one session at
  a time" and "money is a log, not a wallet".
- Paying down the `suggest` list: it is tap-only by design, not by omission.
