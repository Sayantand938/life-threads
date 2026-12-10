import 'package:material_ui/material_ui.dart';

import '../../domain/entities/entities.dart';
import '../theme/palette.dart';

class BotAvatar extends StatelessWidget {
  const BotAvatar({required this.bot, required this.size, super.key});

  final Bot bot;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.accentSoft,
        shape: BoxShape.circle,
      ),
      child: Text(
        bot.initial,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontSize: size * 0.38,
          fontWeight: FontWeight.w600,
          color: palette.accent,
        ),
      ),
    );
  }
}
