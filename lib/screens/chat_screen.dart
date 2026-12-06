import 'package:flutter/services.dart'
    show
        HardwareKeyboard,
        KeyDownEvent,
        KeyEvent,
        LogicalKeyboardKey,
        TextEditingValue,
        TextSelection;
import 'package:material_ui/material_ui.dart';

import '../bots/bot_engine.dart';
import '../bots/bot_registry.dart';
import '../config/app_config.dart';
import '../data/session_store.dart';
import '../models/models.dart';
import '../theme/palette.dart';
import '../widgets/widgets.dart';
import 'settings_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({required this.sessions, required this.theme, super.key});

  /// Storage for the bots that keep state; the chat itself stays in memory.
  final SessionStore sessions;

  /// The app's chosen look, flipped from Settings.
  final ValueNotifier<ThemePreset> theme;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _input = TextEditingController();
  final _composerFocus = FocusNode();
  late final List<ChatThread> _threads;
  late ChatThread _active;

  @override
  void initState() {
    super.initState();
    _threads = AppConfig.bots.map(_newThread).toList();
    _active = _threads.first;
    HardwareKeyboard.instance.addHandler(_onShortcut);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onShortcut);
    _input.dispose();
    _composerFocus.dispose();
    super.dispose();
  }

  /// Behaviour per bot; a bot without an engine stays conversation-only.
  ChatThread _newThread(Bot bot) =>
      ChatThread(bot, engine: engineFor(bot.kind, widget.sessions));

  /// Desktop habit: `/` jumps into the composer from anywhere in the window.
  ///
  /// A window-level handler rather than a widget one, because the key has to
  /// work whatever holds focus — including nothing at all, where no widget in
  /// the tree would ever see it.
  bool _onShortcut(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.slash) {
      return false;
    }
    // already typing: the field gets the character, not the shortcut
    if (_composerFocus.hasFocus) return false;
    // Settings or the replace dialog is on top: the key belongs to it, not to
    // the composer hidden behind it.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return false;

    _composerFocus.requestFocus();
    if (_input.text.isEmpty) {
      // the caret goes after the slash, ready for the command
      _input.value = const TextEditingValue(
        text: '/',
        selection: TextSelection.collapsed(offset: 1),
      );
    }
    return true;
  }

  /// Completes a suggestion, leaving room for arguments: `/tag` → `/tag `.
  void _pickCommand(BotCommand command) {
    final text = '/${command.name}${command.usage.contains(' ') ? ' ' : ''}';
    _input.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _composerFocus.requestFocus();
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _active.say(text, now: DateTime.now());
      _input.clear();
    });
  }

  void _select(ChatThread thread) {
    setState(() => _active = thread);
    _scaffoldKey.currentState?.closeDrawer();
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            SettingsScreen(sessions: widget.sessions, theme: widget.theme),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide =
        MediaQuery.sizeOf(context).width >= AppConfig.sidebarBreakpoint;
    final sidebar = ThreadSidebar(
      threads: _threads,
      activeThread: _active,
      onSelect: _select,
    );
    final panel = ChatPanel(
      thread: _active,
      controller: _input,
      composerFocus: _composerFocus,
      onSend: _send,
      onPickCommand: _pickCommand,
    );

    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: const _AppTitle(),
        actions: [
          IconButton(
            tooltip: AppConfig.settingsTooltip,
            icon: const Icon(AppConfig.settingsIcon),
            onPressed: _openSettings,
          ),
        ],
      ),
      // Narrow screens keep the same sidebar behind a drawer button.
      drawer: wide ? null : Drawer(child: SafeArea(child: sidebar)),
      body: SafeArea(
        top: false,
        child: wide
            ? Row(
                children: [
                  SizedBox(width: AppConfig.sidebarWidth, child: sidebar),
                  VerticalDivider(
                    width: AppConfig.hairline,
                    color: Palette.of(context).divider,
                  ),
                  Expanded(child: panel),
                ],
              )
            : panel,
      ),
    );
  }
}

class _AppTitle extends StatelessWidget {
  const _AppTitle();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: Palette.of(context).accent,
            shape: BoxShape.circle,
          ),
          child: const SizedBox.square(dimension: 9),
        ),
        const SizedBox(width: 10),
        Text(AppConfig.appName),
      ],
    );
  }
}
