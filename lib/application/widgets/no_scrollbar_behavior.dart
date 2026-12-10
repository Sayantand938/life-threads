import 'package:material_ui/material_ui.dart';

/// A [ScrollBehavior] that adds nothing: no scrollbar over the page.
class NoScrollbarBehavior extends ScrollBehavior {
  const NoScrollbarBehavior();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}
