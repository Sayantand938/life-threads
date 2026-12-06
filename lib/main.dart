import 'package:material_ui/material_ui.dart';

import 'life_threads.dart';

/// Entry point: the whole library surface comes through the barrel above.
void main() => runApp(const LifeThreadsApp());

class LifeThreadsApp extends StatelessWidget {
  const LifeThreadsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      home: const ChatScreen(),
    );
  }
}
