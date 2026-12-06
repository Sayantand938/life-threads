# Refactor plan — make the codebase cheap for AI agents

**Done.** Items 1–4 landed in `633b9e1` (mark_links), `f9db2f6` (label_admin),
`2957c94` (AGENTS.md) and `ffa4197` (format gate); the reasoning that outlived
them is in `AGENTS.md` and `STATUS.md`. Kept as the record of why the seams sit
where they do. One premise did not survive contact with the code: `lib/` and
`test/` were already `dart format` clean, so item 4 was one file plus a CI line,
not a whitespace diff over every file.

Goal: an agent that lands in this repo spends its context on the change, not on
finding the right copy of it. Behaviour frozen: same commands, replies, schema, UI.

Baseline at planning time: HEAD `9fb39ea`, tree clean, `flutter analyze` clean,
`flutter test` 122/122, `flutter build linux --debug` builds.

## Done means

- `flutter analyze` clean, `flutter test` 122+ green, `flutter build linux --debug` builds.
- No user-visible string, command, SQLite schema or trigger changed.
- A new agent goes from `AGENTS.md` to the right file without opening `STATUS.md`.
- One commit per item below, each green on its own.

## What repeats, measured

| Duplication | Where | Copies |
|---|---|---|
| tag-link rows (`insert or ignore into X_tags`) | `session_store` ×4, `finance_store` ×2, `todo_store` ×3 | 9 sites |
| tag join + category-name map (`_hydrate`) | the three stores | 3 blocks |
| `create table X_tags` DDL | the three stores | 3 |
| undo-record-restore body | 3 bots × `/edit`, `/rm` | 6 field-specific shapes |
| `/tag` + `/category` admin (~80 lines) | inside `time_bot.dart`, though it is registry-wide | wrong home |

Deliberately **not** merged: `/edit`, `/rm`, `/list` bodies across the bots. They
differ by model, wording and undo semantics; collapsing them behind generics would
shorten the file an agent reads and make it harder to read.

## Items

1. **`lib/data/mark_links.dart`** — one home for the tag-link and hydration idiom:
   `linkTags`, `clearTags`, `categoryNames`, `tagNames`. The three stores keep only
   their own row-to-model mapping. Removes 9 insert sites and 3 hydrate copies.
   Risk: low — SQL text moves, no schema change; `session_store_test`,
   `finance_bot_test` and `todo_bot_test` cover it. Add a test for the
   dynamic-column helper, since it builds SQL from a column name.
2. **`lib/bots/label_admin.dart`** — `/tag` and `/category` handling leaves
   `TimeBot` for a module about the registry, called from `TimeBot.handlers`. The
   command surface and replies are unchanged; `time_bot.dart` goes from 560 to
   ~480 lines with one job. Risk: low, `/tag` and `/category` are tested in
   `time_bot_test.dart`.
3. **`AGENTS.md` at the repo root** (~50 lines) — the map an agent needs before its
   first grep: one line per directory, the frozen invariants (schema is
   additive-only, the `one_running` trigger, undo is one level and in memory, chat
   is not persisted, GUI strings are behaviour), how to add a bot / a store / a
   theme, and the three check commands. Plus one stale line corrected in
   `STATUS.md` (it claims everything is uncommitted; the tree is clean and `main`
   has five commits).
4. **Optional — `dart format` gate**: format `lib/` and `test/`, add
   `dart format --set-exit-if-changed` to `.github/workflows/ci.yml`. Best payoff
   for agents (diffs stop fighting style), worst diff (every file, whitespace
   only). Do it last so items 1-3 stay reviewable.

## Out of scope

Golden tests, new features, the four "Next" items in `STATUS.md`, splitting widget
files for their own sake, dependency bumps.

## Open questions

- Item 4 in or out?
- Commits straight on `main`, or a `refactor/agent-legibility` branch?

## Verified against the code before starting

Whether `session_store`'s `_hydrate` can join the new seam without touching its
migration or backup ordering. It if cannot, that store keeps its own copy and the
plan says so instead of forcing it.
