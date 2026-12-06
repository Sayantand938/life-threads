# life_threads

Life Threads — a chat app where every sidebar entry is a bot that answers slash
commands: a time tracker, a finance tracker and a todo list, sharing one label
registry (`#tag`, `@category`) and one SQLite file.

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

`lib/bots/` holds the engine scaffold and one file per bot; `lib/data/` holds the
SQLite stores and the backup file handling; `lib/models/` the plain data; `lib/widgets/`
the chat UI; `lib/screens/` the chat and settings screens; `lib/theme/` the five themes.
`lib/config/app_config.dart` is the single source of truth for theme-independent UI
literals, and `lib/theme/palette.dart` owns the colours.

Commands, schema, layout and the known gaps live in [STATUS.md](STATUS.md).
