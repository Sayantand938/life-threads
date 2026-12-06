import 'package:material_ui/material_ui.dart';

/// The five looks the app ships with. A preset names its tokens exactly as the
/// design does — page, sidebar, surface, hover, active, line, text, muted,
/// faint, accent — so a widget asks for a colour by role and a new theme is one
/// enum value and nothing else in the app changes.
enum ThemePreset {
  paper(
    'Paper',
    page: Color(0xFFF6F1E7),
    sidebar: Color(0xFFEFE8DA),
    surface: Color(0xFFFBF8F1),
    hover: Color(0xFFECE4D4),
    active: Color(0xFFE8DCC4),
    line: Color(0xFFDDD3BE),
    text: Color(0xFF2B2620),
    muted: Color(0xFF7A6F5E),
    faint: Color(0xFFA89D89),
    accent: Color(0xFFB8643A),
    accentHover: Color(0xFF9D5230),
    accentSoft: Color(0xFFF3E1D4),
    onAccent: Color(0xFFFFFFFF),
  ),
  slate(
    'Slate',
    page: Color(0xFFF4F6F9),
    sidebar: Color(0xFFEEF1F6),
    surface: Color(0xFFFFFFFF),
    hover: Color(0xFFEAEEF4),
    active: Color(0xFFDFE7F3),
    line: Color(0xFFD9E0EA),
    text: Color(0xFF1C2530),
    muted: Color(0xFF5F6C7D),
    faint: Color(0xFF94A0B0),
    accent: Color(0xFF2F6BB0),
    accentHover: Color(0xFF255A96),
    accentSoft: Color(0xFFE3EEFA),
    onAccent: Color(0xFFFFFFFF),
  ),
  sage(
    'Sage',
    page: Color(0xFFF3F6F0),
    sidebar: Color(0xFFECF1E8),
    surface: Color(0xFFFCFDFB),
    hover: Color(0xFFE7EEE2),
    active: Color(0xFFDBE6D4),
    line: Color(0xFFD3DDCB),
    text: Color(0xFF232B22),
    muted: Color(0xFF667262),
    faint: Color(0xFF98A493),
    accent: Color(0xFF4A7C4E),
    accentHover: Color(0xFF3D6841),
    accentSoft: Color(0xFFE1EDDC),
    onAccent: Color(0xFFFFFFFF),
  ),
  ink(
    'Ink',
    page: Color(0xFF17130F),
    sidebar: Color(0xFF120F0C),
    surface: Color(0xFF211B16),
    hover: Color(0xFF2A231D),
    active: Color(0xFF33291F),
    line: Color(0xFF352D25),
    text: Color(0xFFEFE6DA),
    muted: Color(0xFFA69A8A),
    faint: Color(0xFF6F6557),
    accent: Color(0xFFE0955F),
    accentHover: Color(0xFFEAA676),
    accentSoft: Color(0xFF3A2A1D),
    onAccent: Color(0xFF1A1009),
    dark: true,
  ),
  midnight(
    'Midnight',
    page: Color(0xFF14171C),
    sidebar: Color(0xFF101216),
    surface: Color(0xFF1B1F26),
    hover: Color(0xFF1F2530),
    active: Color(0xFF2A3140),
    line: Color(0xFF262B33),
    text: Color(0xFFECEFF4),
    muted: Color(0xFF98A1B0),
    faint: Color(0xFF646D7C),
    accent: Color(0xFF7AA7F0),
    accentHover: Color(0xFF93B8F5),
    accentSoft: Color(0xFF232D45),
    onAccent: Color(0xFF0C1224),
    dark: true,
  );

  const ThemePreset(
    this.label, {
    required this.page,
    required this.sidebar,
    required this.surface,
    required this.hover,
    required this.active,
    required this.line,
    required this.text,
    required this.muted,
    required this.faint,
    required this.accent,
    required this.accentHover,
    required this.accentSoft,
    required this.onAccent,
    this.dark = false,
  });

  /// Name shown in Settings.
  final String label;

  /// The window background.
  final Color page;

  /// The sidebar, and the plates that sit on the page.
  final Color sidebar;

  /// Cards, the composer, the floating surfaces.
  final Color surface;

  /// A row under the pointer.
  final Color hover;

  /// A row that is selected.
  final Color active;

  /// Every hairline, and the scrollbar thumb.
  final Color line;

  /// Body text.
  final Color text;

  /// Secondary text: taglines, hints, descriptions.
  final Color muted;

  /// Third tone: placeholders, the sidebar's section label.
  final Color faint;

  final Color accent;
  final Color accentHover;

  /// The accent as a wash: avatars, icon chips, the selected theme row.
  final Color accentSoft;

  /// Text and icons drawn on [accent].
  final Color onAccent;

  final bool dark;

  /// The preset called [name], or [paper] for anything unknown — an older or
  /// hand-edited settings row must not break the app.
  static ThemePreset named(String? name) =>
      values.firstWhere((preset) => preset.name == name, orElse: () => paper);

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
    required this.rowTint,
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
    rowTint: preset.text.withValues(alpha: preset.dark ? 0.06 : 0.04),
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

  /// The alternating tint inside a reply list.
  final Color rowTint;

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
      rowTint: mix(rowTint, other.rowTint),
      dark: dark,
    );
  }
}
