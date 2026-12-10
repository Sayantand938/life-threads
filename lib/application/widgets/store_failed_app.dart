import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';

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
