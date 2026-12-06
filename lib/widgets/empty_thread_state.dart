import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../models/models.dart';
import '../theme/palette.dart';

class EmptyThreadState extends StatelessWidget {
  const EmptyThreadState({required this.bot, super.key});

  final Bot bot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            AppConfig.emptyIcon,
            size: AppConfig.emptyIconSize,
            color: Palette.of(context).accentMuted,
          ),
          const SizedBox(height: 14),
          Text(AppConfig.emptyTitle, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 4),
          Text(AppConfig.emptyHint(bot), style: theme.textTheme.labelLarge),
        ],
      ),
    );
  }
}
