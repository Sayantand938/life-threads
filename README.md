# life_threads

Life Threads — a chat app where every sidebar entry is a bot that answers slash
commands: a time tracker, a finance tracker and a todo list, sharing one label
registry (`#tag`, `@category`) and one SQLite file. A fourth bot, the AI Agent,
turns plain words — in its own thread, or after `@ai` in any thread — into the
other bots' commands, via any OpenAI-compatible endpoint (OpenAI, OpenRouter,
Groq, NVIDIA's hosted NIM catalog, or a local Ollama/LM Studio/NVIDIA NIM)
configured under Settings → AI Agent.

Headless too: `dart run bin/life_threads.dart "stop the timer"` runs the same
bots, database and AI Agent from a terminal (one-shot or a stdin loop) —
`--bot time|finance|todo` for slash commands, `--db`/`$LIFE_THREADS_DB` for
the database file (default: the GUI's own), `$NVIDIA_API_KEY` to override the
saved AI key. `--settings`/`--set key=value` show and edit the AI Agent
settings (key always masked) and `--backup-export`/`--backup-import` move the
same backup JSON the GUI writes. `--help` lists it all.

Platforms: Android, Linux, Windows. Web and iOS are intentionally not scaffolded.

## Checks

```bash
flutter analyze
flutter test
flutter build linux --debug
```

Both checks must be clean. `linux/compile_commands.json` is generated per machine
(absolute GTK + Flutter engine include paths) so clangd can read the C++ runner; it is
gitignored — regenerate it after a Flutter SDK upgrade.

## Where things are

Three layers, dependencies pointing inward only (`application` → `domain` → `core`):
`lib/application/` is the Flutter app — screens, one widget per file in `lib/application/widgets/`,
the theme, and the SQLite adapters in `lib/application/data/`; `lib/domain/` is the
business logic — plain entities, the bot engines, and the store contracts (`SessionStore`,
`FinanceStore`, `TodoStore`) the SQLite adapters implement; `lib/core/` is pure-Dart
shared kernel — `lib/core/config/app_config.dart` (every theme-independent literal) and
`lib/core/formatting/bot_text.dart`. `lib/main.dart` only bootstraps; `lib/life_threads.dart`
is the barrel tests and entry points import.

Commands, schema, layout and the known gaps live in [STATUS.md](STATUS.md).
