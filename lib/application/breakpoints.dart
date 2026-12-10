import 'package:material_ui/material_ui.dart';

import '../core/config/app_config.dart';

/// The one narrow-window check, so "below the sidebar breakpoint" is spelled
/// once instead of being recomputed (and possibly drifting) in every widget.
extension BuildContextNarrow on BuildContext {
  bool get isNarrow =>
      MediaQuery.sizeOf(this).width < AppConfig.sidebarBreakpoint;
}
