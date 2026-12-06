import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../models/models.dart';

class BotAvatar extends StatelessWidget {
  const BotAvatar({required this.bot, required this.size, super.key});

  final Bot bot;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppConfig.accent.withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      child: Text(
        bot.initial,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontSize: size * 0.45,
          fontWeight: FontWeight.w600,
          color: AppConfig.accent,
        ),
      ),
    );
  }
}
