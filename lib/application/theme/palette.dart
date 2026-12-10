import 'package:material_ui/material_ui.dart';

import 'theme_preset.dart';

export 'theme_preset.dart';

/// The [Palette] a preset resolves to.
extension ThemePresetPalette on ThemePreset {
  Palette get palette => Palette.from(this);
}

/// The resolved colours of a [ThemePreset]: everything the widgets paint with.
/// Built once per theme, so no widget mixes a tone by hand and a theme switch
/// reaches the whole app at the same time.
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette._({
    required this.ink,
    required this.paper,
    required this.sidebarSurface,
    required this.surface,
    required this.hover,
    required this.active,
    required this.line,
    required this.muted,
    required this.faint,
    required this.accent,
    required this.accentHover,
    required this.accentSoft,
    required this.onAccent,
    required this.outgoingBubble,
    required this.onOutgoing,
    required this.dark,
  });

  factory Palette.from(ThemePreset preset) => Palette._(
    ink: preset.text,
    paper: preset.page,
    sidebarSurface: preset.sidebar,
    surface: preset.surface,
    hover: preset.hover,
    active: preset.active,
    line: preset.line,
    muted: preset.muted,
    faint: preset.faint,
    accent: preset.accent,
    accentHover: preset.accentHover,
    accentSoft: preset.accentSoft,
    onAccent: preset.onAccent,
    // The bubble is the one surface the mockup does not draw: keep the app's
    // own contrast instead of inventing a new plate for it.
    outgoingBubble: preset.dark
        ? _mix(preset.page, preset.accent, 0.22)
        : preset.text,
    onOutgoing: preset.dark ? preset.text : preset.page,
    dark: preset.dark,
  );

  /// The palette the app is currently painting with, or the default one when
  /// there is no [Theme] above [context] (a widget test pumping a bare
  /// `MaterialApp`, say).
  static Palette of(BuildContext context) =>
      Theme.of(context).extension<Palette>() ?? ThemePreset.paper.palette;

  final Color ink;
  final Color paper;
  final Color sidebarSurface;
  final Color surface;
  final Color hover;
  final Color active;
  final Color line;
  final Color muted;
  final Color faint;
  final Color accent;
  final Color accentHover;
  final Color accentSoft;

  /// Text and icons drawn on [accent].
  final Color onAccent;

  /// My own message bubble, and the text on it.
  final Color outgoingBubble;
  final Color onOutgoing;

  final bool dark;

  /// A floating card: the pill header, the settings button, the composer.
  List<BoxShadow> get shadow => dark
      ? [BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 2)]
      : [
          BoxShadow(
            color: const Color(0xFF101828).withValues(alpha: 0.10),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: const Color(0xFF101828).withValues(alpha: 0.08),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ];

  /// A menu lifted off the page: the command list.
  List<BoxShadow> get overlayShadow => dark
      ? [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ]
      : [
          BoxShadow(
            color: const Color(0xFF101828).withValues(alpha: 0.14),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: const Color(0xFF101828).withValues(alpha: 0.08),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ];

  static Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(Palette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return Palette._(
      ink: mix(ink, other.ink),
      paper: mix(paper, other.paper),
      sidebarSurface: mix(sidebarSurface, other.sidebarSurface),
      surface: mix(surface, other.surface),
      hover: mix(hover, other.hover),
      active: mix(active, other.active),
      line: mix(line, other.line),
      muted: mix(muted, other.muted),
      faint: mix(faint, other.faint),
      accent: mix(accent, other.accent),
      accentHover: mix(accentHover, other.accentHover),
      accentSoft: mix(accentSoft, other.accentSoft),
      onAccent: mix(onAccent, other.onAccent),
      outgoingBubble: mix(outgoingBubble, other.outgoingBubble),
      onOutgoing: mix(onOutgoing, other.onOutgoing),
      dark: dark,
    );
  }
}
