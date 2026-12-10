import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../theme/palette.dart';

/// A titled group: heading, hint, then its content.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    required this.title,
    required this.hint,
    required this.child,
    super.key,
  });

  final String title;
  final String hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: theme.textTheme.titleMedium),
        const SizedBox(height: AppConfig.bubbleGap),
        Text(
          hint,
          style: theme.textTheme.bodyMedium?.copyWith(color: palette.muted),
        ),
        const SizedBox(height: AppConfig.emptyArtGap),
        child,
      ],
    );
  }
}
