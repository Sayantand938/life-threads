# life_threads

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Dev notes

- Platforms: Android, Linux, Windows. Web/iOS are intentionally not scaffolded.
- `flutter analyze` and `flutter test` are the checks; both must be clean.
- `linux/compile_commands.json` is generated per machine (absolute GTK + Flutter
  engine include paths) so clangd can read the C++ runner. It is gitignored;
  regenerate it after a Flutter SDK upgrade.
