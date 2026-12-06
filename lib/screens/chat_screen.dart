import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../models/models.dart';
import '../widgets/widgets.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _threads = AppConfig.bots.map(ChatThread.new).toList();
  final _input = TextEditingController();
  late ChatThread _active = _threads.first;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _active.messages.add(ChatMessage(text));
      _input.clear();
    });
  }

  void _select(ChatThread thread) {
    setState(() => _active = thread);
    _scaffoldKey.currentState?.closeDrawer();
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
    final panel = ChatPanel(thread: _active, controller: _input, onSend: _send);

    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(title: const _AppTitle()),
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
                    color: AppConfig.ink.withValues(alpha: 0.08),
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
        const DecoratedBox(
          decoration: BoxDecoration(
            color: AppConfig.accent,
            shape: BoxShape.circle,
          ),
          child: SizedBox.square(dimension: 9),
        ),
        const SizedBox(width: 10),
        Text(AppConfig.appName),
      ],
    );
  }
}
