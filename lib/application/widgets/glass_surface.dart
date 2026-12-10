import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../theme/palette.dart';

/// The design's floating chrome: the surface at 88% over a blurred backdrop,
/// hairlined and shadowed. Used by the thread header, the settings button, the
/// composer and the settings page's back button.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    required this.child,
    required this.radius,
    this.padding = EdgeInsets.zero,
    this.borderColor,
    super.key,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  /// The hairline's colour: the palette's line unless the caller lightens it.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final corners = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: corners,
        boxShadow: palette.shadow,
      ),
      child: ClipRRect(
        borderRadius: corners,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: AppConfig.glassBlurSigma,
            sigmaY: AppConfig.glassBlurSigma,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.surface.withValues(alpha: 0.88),
              borderRadius: corners,
              border: Border.all(
                color: borderColor ?? palette.line,
                width: AppConfig.hairline,
              ),
            ),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}
