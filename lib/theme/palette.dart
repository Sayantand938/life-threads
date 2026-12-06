import 'package:material_ui/material_ui.dart';

/// The five looks the app ships with. A preset names only its few base hues;
/// [Palette] derives every other colour from them, so a new theme is one enum
/// value and nothing else in the app changes.
enum ThemePreset {
  paper(
    'Paper',
    text: Color(0xFF2E2A26),
    page: Color(0xFFF7F2E9),
    accent: Color(0xFFB8613E),
    sidebar: Color(0xFFF2ECE0),
  ),
  slate(
    'Slate',
    text: Color(0xFF1F2A37),
    page: Color(0xFFF2F5F8),
    accent: Color(0xFF35699B),
    sidebar: Color(0xFFE6EBF1),
  ),
  sage(
    'Sage',
    text: Color(0xFF243027),
    page: Color(0xFFF1F5ED),
    accent: Color(0xFF48714F),
    sidebar: Color(0xFFE6EDDF),
  ),
  ink(
    'Ink',
    text: Color(0xFFEDE6DA),
    page: Color(0xFF1B1815),
    accent: Color(0xFFD98E5F),
    sidebar: Color(0xFF151311),
    dark: true,
  ),
  midnight(
    'Midnight',
    text: Color(0xFFE3E8EF),
    page: Color(0xFF14171C),
    accent: Color(0xFF7FA8D9),
    sidebar: Color(0xFF0E1115),
    dark: true,
  );

  const ThemePreset(
    this.label, {
    required this.text,
    required this.page,
    required this.accent,
    required this.sidebar,
    this.dark = false,
  });

  /// Name shown in Settings.
  final String label;

  /// Body text, borders and every tone derived from them.
  final Color text;

  /// The window background.
  final Color page;

  final Color accent;
  final Color sidebar;
  final bool dark;

  /// The preset called [name], or [paper] for anything unknown — an older or
  /// hand-edited settings row must not break the app.
  static ThemePreset named(String? name) =>
      values.firstWhere((preset) => preset.name == name, orElse: () => paper);

  Palette get palette => Palette.from(this);
}

/// The resolved colours of a [ThemePreset]: everything the widgets paint with.
/// Derived once here, so no widget mixes a tone by hand and a theme switch
/// reaches the whole app at the same time.
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette._({
    required this.ink,
    required this.paper,
    required this.accent,
    required this.onAccent,
    required this.outgoingBubble,
    required this.onOutgoing,
    required this.sidebarSurface,
    required this.cardSurface,
    required this.composerSurface,
    required this.divider,
    required this.border,
    required this.hint,
    required this.muted,
    required this.accentWash,
    required this.accentSoft,
    required this.accentMuted,
    required this.rowTint,
  });

  factory Palette.from(ThemePreset preset) {
    final dark = preset.dark;
    // A light theme cards on white; a dark one lifts the card off the page.
    final card = dark ? _mix(preset.page, Colors.white, 0.06) : Colors.white;
    return Palette._(
      ink: preset.text,
      paper: preset.page,
      accent: preset.accent,
      onAccent: dark ? preset.page : Colors.white,
      outgoingBubble: dark
          ? _mix(preset.page, preset.accent, 0.22)
          : preset.text,
      onOutgoing: dark ? preset.text : preset.page,
      sidebarSurface: preset.sidebar,
      cardSurface: card,
      composerSurface: card,
      divider: preset.text.withValues(alpha: dark ? 0.12 : 0.08),
      border: preset.text.withValues(alpha: dark ? 0.16 : 0.12),
      hint: preset.text.withValues(alpha: dark ? 0.45 : 0.4),
      muted: preset.text.withValues(alpha: dark ? 0.6 : 0.55),
      accentWash: preset.accent.withValues(alpha: dark ? 0.16 : 0.1),
      accentSoft: preset.accent.withValues(alpha: dark ? 0.22 : 0.14),
      accentMuted: preset.accent.withValues(alpha: dark ? 0.65 : 0.5),
      rowTint: preset.text.withValues(alpha: dark ? 0.06 : 0.04),
    );
  }

  /// The palette the app is currently painting with, or the default one when
  /// there is no [Theme] above [context] (a widget test pumping a bare
  /// `MaterialApp`, say).
  static Palette of(BuildContext context) =>
      Theme.of(context).extension<Palette>() ?? ThemePreset.paper.palette;

  final Color ink;
  final Color paper;
  final Color accent;

  /// Text and icons drawn on [accent].
  final Color onAccent;

  /// My own message bubble, and the text on it.
  final Color outgoingBubble;
  final Color onOutgoing;

  final Color sidebarSurface;
  final Color cardSurface;
  final Color composerSurface;

  final Color divider;
  final Color border;
  final Color hint;
  final Color muted;
  final Color accentWash;
  final Color accentSoft;
  final Color accentMuted;
  final Color rowTint;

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
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      outgoingBubble: mix(outgoingBubble, other.outgoingBubble),
      onOutgoing: mix(onOutgoing, other.onOutgoing),
      sidebarSurface: mix(sidebarSurface, other.sidebarSurface),
      cardSurface: mix(cardSurface, other.cardSurface),
      composerSurface: mix(composerSurface, other.composerSurface),
      divider: mix(divider, other.divider),
      border: mix(border, other.border),
      hint: mix(hint, other.hint),
      muted: mix(muted, other.muted),
      accentWash: mix(accentWash, other.accentWash),
      accentSoft: mix(accentSoft, other.accentSoft),
      accentMuted: mix(accentMuted, other.accentMuted),
      rowTint: mix(rowTint, other.rowTint),
    );
  }
}
