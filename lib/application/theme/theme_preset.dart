import 'package:material_ui/material_ui.dart';

/// The ten looks the app ships with: five families, each in a light and a dark
/// variant — Paper/Ink, Slate/Midnight, Sage/Grove, Rose/Berry, Sky/Ocean —
/// so System mode can follow the OS within the family the user picked. A
/// preset names its tokens exactly as the design does — page, sidebar, surface,
/// hover, active, line, text, muted, faint, accent — so a widget asks for a
/// colour by role and a new theme is one enum value and nothing else in the
/// app changes.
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
  ),
  grove(
    'Grove',
    page: Color(0xFF131A13),
    sidebar: Color(0xFF0F150F),
    surface: Color(0xFF1B241B),
    hover: Color(0xFF243024),
    active: Color(0xFF2E402F),
    line: Color(0xFF2A382A),
    text: Color(0xFFEAF0E4),
    muted: Color(0xFFA3B39B),
    faint: Color(0xFF6F8269),
    accent: Color(0xFF9CC48A),
    accentHover: Color(0xFFB2D4A0),
    accentSoft: Color(0xFF2A3D22),
    onAccent: Color(0xFF14200E),
    dark: true,
  ),
  rose(
    'Rose',
    page: Color(0xFFFAF3F5),
    sidebar: Color(0xFFF6E9ED),
    surface: Color(0xFFFFFCFD),
    hover: Color(0xFFF3E2E8),
    active: Color(0xFFEBD3DE),
    line: Color(0xFFE3CBD6),
    text: Color(0xFF34222A),
    muted: Color(0xFF84616F),
    faint: Color(0xFFB28E9D),
    accent: Color(0xFFB23A5B),
    accentHover: Color(0xFF9C2F4E),
    accentSoft: Color(0xFFF7E0E8),
    onAccent: Color(0xFFFFFFFF),
  ),
  berry(
    'Berry',
    page: Color(0xFF1E141B),
    sidebar: Color(0xFF180F16),
    surface: Color(0xFF281C24),
    hover: Color(0xFF34252F),
    active: Color(0xFF412E3B),
    line: Color(0xFF3A2A35),
    text: Color(0xFFF3E7EE),
    muted: Color(0xFFB09CA8),
    faint: Color(0xFF7E6672),
    accent: Color(0xFFE58AA8),
    accentHover: Color(0xFFEFA3BC),
    accentSoft: Color(0xFF3D2432),
    onAccent: Color(0xFF2B0E1B),
    dark: true,
  ),
  sky(
    'Sky',
    page: Color(0xFFF2F7FC),
    sidebar: Color(0xFFE9F1F8),
    surface: Color(0xFFFCFEFF),
    hover: Color(0xFFE1EDF7),
    active: Color(0xFFCBDEF1),
    line: Color(0xFFC9D9EA),
    text: Color(0xFF1D2B3A),
    muted: Color(0xFF5A7186),
    faint: Color(0xFF93A9BE),
    accent: Color(0xFF2273C4),
    accentHover: Color(0xFF1B5FA6),
    accentSoft: Color(0xFFDDEBF9),
    onAccent: Color(0xFFFFFFFF),
  ),
  ocean(
    'Ocean',
    page: Color(0xFF101C26),
    sidebar: Color(0xFF0B141D),
    surface: Color(0xFF182634),
    hover: Color(0xFF1E3245),
    active: Color(0xFF283F57),
    line: Color(0xFF24384D),
    text: Color(0xFFE6F0F8),
    muted: Color(0xFF93AABF),
    faint: Color(0xFF5F788F),
    accent: Color(0xFF7FB8E8),
    accentHover: Color(0xFF9CCBF2),
    accentSoft: Color(0xFF1C3448),
    onAccent: Color(0xFF0A1A29),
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

  /// Settings order: each family with its light variant then its dark one, so
  /// a counterpart is always the row below its pair.
  static const displayOrder = [
    paper,
    ink,
    slate,
    midnight,
    sage,
    grove,
    rose,
    berry,
    sky,
    ocean,
  ];

  /// The other variant of this family: Paper's is Ink, Sage's is Grove.
  ThemePreset get counterpart => switch (this) {
    ThemePreset.paper => ThemePreset.ink,
    ThemePreset.ink => ThemePreset.paper,
    ThemePreset.slate => ThemePreset.midnight,
    ThemePreset.midnight => ThemePreset.slate,
    ThemePreset.sage => ThemePreset.grove,
    ThemePreset.grove => ThemePreset.sage,
    ThemePreset.rose => ThemePreset.berry,
    ThemePreset.berry => ThemePreset.rose,
    ThemePreset.sky => ThemePreset.ocean,
    ThemePreset.ocean => ThemePreset.sky,
  };

  /// This family's variant for [brightness]: itself when it already matches,
  /// its [counterpart] when it does not.
  ThemePreset variantFor(Brightness brightness) =>
      dark == (brightness == Brightness.dark) ? this : counterpart;
}

/// What the app paints with: a family ([preset], either variant anchors it)
/// and how its brightness is chosen ([mode]). Persisted as the pair of setting
/// rows `theme` and `theme_mode`; older installs stored only the preset, and
/// [ThemeChoice.restore] keeps those painting exactly what they chose.
@immutable
class ThemeChoice {
  const ThemeChoice({required this.preset, required this.mode});

  /// The family in force; either variant names the same family.
  final ThemePreset preset;

  /// System follows the OS brightness, Light and Dark pin a variant.
  final ThemeMode mode;

  /// The choice stored under [presetName] and [modeName]. A stored preset
  /// with no stored mode — every install before modes existed — pins that
  /// preset's own brightness; nothing stored at all defaults to following
  /// the system within Paper.
  factory ThemeChoice.restore(String? presetName, String? modeName) {
    final preset = ThemePreset.named(presetName);
    final mode = switch (modeName) {
      'system' => ThemeMode.system,
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => null,
    };
    if (mode != null) return ThemeChoice(preset: preset, mode: mode);
    final known = ThemePreset.values.any((p) => p.name == presetName);
    if (!known) return ThemeChoice(preset: preset, mode: ThemeMode.system);
    return ThemeChoice(
      preset: preset,
      mode: preset.dark ? ThemeMode.dark : ThemeMode.light,
    );
  }

  /// The preset this choice paints under a platform of [brightness].
  ThemePreset effectiveFor(Brightness brightness) =>
      preset.variantFor(switch (mode) {
        ThemeMode.system => brightness,
        ThemeMode.light => Brightness.light,
        ThemeMode.dark => Brightness.dark,
      });

  ThemeChoice copyWith({ThemePreset? preset, ThemeMode? mode}) =>
      ThemeChoice(preset: preset ?? this.preset, mode: mode ?? this.mode);

  @override
  bool operator ==(Object other) =>
      other is ThemeChoice && other.preset == preset && other.mode == mode;

  @override
  int get hashCode => Object.hash(preset, mode);
}
