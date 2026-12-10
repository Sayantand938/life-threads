import 'package:flutter/services.dart'
    show
        HardwareKeyboard,
        KeyDownEvent,
        KeyEvent,
        LogicalKeyboardKey,
        TextEditingValue,
        TextSelection;
import 'package:material_ui/material_ui.dart';

import '../../domain/bots/ai_bot.dart';
import '../../domain/bots/bot_engine.dart';
import '../../domain/bots/bot_registry.dart';
import '../../domain/services/ai_client.dart';
import '../data/openai_compatible_client.dart';
import '../../core/config/app_config.dart';
import '../../domain/repositories/session_store.dart';
import '../../domain/entities/entities.dart';
import '../theme/palette.dart';
import '../widgets/widgets.dart';
import 'settings_screen.dart';
import '../breakpoints.dart';
import '../../domain/bots/bot_catalog.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({required this.sessions, required this.theme, super.key});

  /// Storage for the bots that keep state; the chat itself stays in memory.
  final SessionStore sessions;

  /// The app's chosen look, flipped from Settings.
  final ValueNotifier<ThemeChoice> theme;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _input = TextEditingController();
  final _composerFocus = FocusNode();
  late final List<ChatThread> _threads;
  late ChatThread _active;

  /// An AI call is in flight: the send button stands down and the panel
  /// shows it is thinking, instead of the composer looking dead.
  bool _aiBusy = false;

  @override
  void initState() {
    super.initState();
    _threads = BotCatalog.bots.map(_newThread).toList();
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
  /// Every thread also gets the AI Agent, so `@ai …` works anywhere —
  /// the concrete HTTP client is built here, in the application layer,
  /// and handed down through the registry.
  ChatThread _newThread(Bot bot) {
    AiClient clientFor(AiConfig config) => OpenAiCompatibleClient(config);
    return ChatThread(
      bot,
      engine: engineFor(bot.kind, widget.sessions, aiClient: clientFor),
      aiEngine: engineFor(
        BotKind.aiAgent,
        widget.sessions,
        aiClient: clientFor,
      ),
    );
  }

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

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _aiBusy) return;
    _input.clear();

    // Plain words in the AI thread, or an `@ai …` anywhere else, take
    // the async path; every other message is answered on the spot.
    final viaAi =
        (_active.engine?.acceptsPlainText ?? false) ||
        AiAgentBot.aiRequest(text) != null;
    if (!viaAi) {
      setState(() => _active.say(text, now: DateTime.now()));
      return;
    }

    setState(() => _aiBusy = true);
    await _active.sayAsync(
      text,
      now: DateTime.now(),
      // the user's bubble shows before the model answers
      onUserAdded: () {
        if (mounted) setState(() {});
      },
    );
    if (mounted) setState(() => _aiBusy = false);
  }

  void _select(ChatThread thread) {
    setState(() => _active = thread);
    // A narrow window keeps the list in a drawer: picking a bot puts it away.
    if (context.isNarrow) {
      _scaffoldKey.currentState?.closeDrawer();
    }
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
    final narrow = context.isNarrow;
    final sidebar = ThreadSidebar(
      threads: _threads,
      activeThread: _active,
      onSelect: _select,
    );
    final panel = ChatPanel(
      thread: _active,
      controller: _input,
      composerFocus: _composerFocus,
      aiBusy: _aiBusy,
      onSend: _send,
      onPickCommand: _pickCommand,
      onOpenSettings: _openSettings,
      onOpenMenu: narrow ? () => _scaffoldKey.currentState?.openDrawer() : null,
    );

    // No app bar: the design floats the thread's own header and the settings
    // button over the conversation, so both belong to the panel. A narrow window
    // keeps the bot list off-screen and slides it over the top instead of
    // docking it, so the conversation gets the whole width.
    //
    // The body shrinks when the keyboard opens, so the composer rides above it.
    return Scaffold(
      key: _scaffoldKey,
      drawer: narrow
          ? Drawer(
              width: AppConfig.sidebarWidth,
              backgroundColor: Palette.of(context).sidebarSurface,
              child: SafeArea(child: sidebar),
            )
          : null,
      body: SafeArea(
        child: narrow
            ? panel
            : Row(
                children: [
                  SizedBox(width: AppConfig.sidebarWidth, child: sidebar),
                  Expanded(child: panel),
                ],
              ),
      ),
    );
  }
}
