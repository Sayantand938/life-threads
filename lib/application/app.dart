import 'package:material_ui/material_ui.dart';

import '../core/config/app_config.dart';
import '../domain/repositories/session_store.dart';
import 'screens/chat_screen.dart';
import 'theme/app_theme.dart';
import 'theme/palette.dart';

/// The app root: holds the chosen theme and paints the chat under it.
///
/// The choice is a family plus a mode. Both variants of the family are handed
/// to [MaterialApp] as its light and dark themes, so System mode follows the
/// OS — including flipping live when the OS flips — with no brightness
/// plumbing here.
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
    ThemeChoice.restore(
      widget.sessions.setting(SessionStore.themeKey),
      widget.sessions.setting(SessionStore.themeModeKey),
    ),
  );

  @override
  void dispose() {
    _theme.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeChoice>(
      valueListenable: _theme,
      builder: (context, choice, _) => MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        themeMode: choice.mode,
        theme: AppTheme.build(choice.preset.variantFor(Brightness.light)),
        darkTheme: AppTheme.build(choice.preset.variantFor(Brightness.dark)),
        home: ChatScreen(sessions: widget.sessions, theme: _theme),
      ),
    );
  }
}
