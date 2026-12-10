import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../theme/app_icons.dart';
import 'settings_action_button.dart';

/// Export and Import, side by side on a wide window, stacked on a narrow one.
class SettingsBackupActions extends StatelessWidget {
  const SettingsBackupActions({
    required this.narrow,
    required this.busy,
    required this.onExport,
    required this.onImport,
    super.key,
  });

  final bool narrow;
  final bool busy;
  final VoidCallback onExport;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final export = SettingsActionButton(
      label: AppConfig.exportLabel,
      icon: AppIcons.export,
      primary: true,
      onPressed: busy ? null : onExport,
    );
    final import = SettingsActionButton(
      label: AppConfig.importLabel,
      icon: AppIcons.import,
      onPressed: busy ? null : onImport,
    );
    if (narrow) {
      return Column(
        children: [
          export,
          const SizedBox(height: AppConfig.actionGap),
          import,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: export),
        const SizedBox(width: AppConfig.actionGap),
        Expanded(child: import),
      ],
    );
  }
}
