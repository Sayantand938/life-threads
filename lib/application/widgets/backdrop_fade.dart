import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';

/// The canvas tone fading out, painted behind the floating chrome so a message
/// does not bleed across a pill's edge. Never takes a pointer.
class BackdropFade extends StatelessWidget {
  const BackdropFade({required this.solidAtBottom, super.key});

  /// Which edge is solid: the composer fades upward, the header downward.
  final bool solidAtBottom;

  @override
  Widget build(BuildContext context) {
    final page = Palette.of(context).paper;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: solidAtBottom ? Alignment.bottomCenter : Alignment.topCenter,
            end: solidAtBottom ? Alignment.topCenter : Alignment.bottomCenter,
            // Solid under the chrome, then gone: the hue stays the canvas tone
            // as it thins, unlike a fade to transparent black.
            colors: [page, page, page.withValues(alpha: 0)],
            stops: const [0, 0.45, 1],
          ),
        ),
      ),
    );
  }
}
