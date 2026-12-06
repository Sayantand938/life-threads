import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';

/// The one column the conversation and the composer share: the same horizontal
/// gutter, the same max width, centred. A message lines up with the input box's
/// edge because both are built here, not because two copies of the numbers agree.
///
/// It is applied inside the scroll view's full-width box, so the scrollbar stays
/// on the pane's edge while the content is inset to the composer's width.
class ComposerColumn extends StatelessWidget {
  const ComposerColumn({required this.child, super.key});

  final Widget child;

  /// The gutter either side of the column, which narrows with the window.
  static double gutterOf(BuildContext context) =>
      MediaQuery.sizeOf(context).width < AppConfig.sidebarBreakpoint
      ? AppConfig.narrowInset
      : AppConfig.composerGutter;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: gutterOf(context)),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppConfig.composerMaxWidth),
        child: child,
      ),
    ),
  );
}
