import 'package:material_ui/material_ui.dart';

import 'life_threads.dart';

/// Entry point: the whole library surface comes through the barrel above.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Only the open can fail this way; nothing else in the app works without it,
  // so an explanation beats a window that paints nothing.
  final SessionStore sessions;
  try {
    sessions = await SessionStore.open();
  } catch (error) {
    runApp(StoreFailedApp(error: error));
    return;
  }
  runApp(LifeThreadsApp(sessions: sessions));
}

/// What opens when the database cannot: the reason, and nothing else.
class StoreFailedApp extends StatelessWidget {
  const StoreFailedApp({required this.error, super.key});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(AppConfig.gutter),
          child: Builder(
            builder: (context) => Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppConfig.storeErrorTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppConfig.cardGap),
                Text(AppConfig.storeErrorHint),
                const SizedBox(height: AppConfig.inlineGap),
                Text(
                  '$error',
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: ThemePreset.paper.palette.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LifeThreadsApp extends StatefulWidget {
  const LifeThreadsApp({required this.sessions, super.key});

  /// Session storage. Only sessions are persisted; the chat stays in memory.
  final SessionStore sessions;

  @override
  State<LifeThreadsApp> createState() => _LifeThreadsAppState();
}

class _LifeThreadsAppState extends State<LifeThreadsApp> {
  /// The chosen look, remembered in the database so it survives a restart.
  late final _theme = ValueNotifier(
    ThemePreset.named(widget.sessions.setting(SessionStore.themeKey)),
  );

  @override
  void dispose() {
    _theme.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemePreset>(
      valueListenable: _theme,
      builder: (context, preset, _) => MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(preset),
        home: ChatScreen(sessions: widget.sessions, theme: _theme),
      ),
    );
  }
}
