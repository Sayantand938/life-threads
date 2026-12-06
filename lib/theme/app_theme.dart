import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'palette.dart';

abstract final class AppTheme {
  /// Builds the theme for [preset]; the palette travels with it as a
  /// [ThemeExtension], so every widget reads the same resolved colours.
  static ThemeData build([ThemePreset preset = ThemePreset.paper]) {
    final palette = preset.palette;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: palette.accent,
          brightness: preset.dark ? Brightness.dark : Brightness.light,
        ).copyWith(
          primary: palette.accent,
          onPrimary: palette.onAccent,
          surface: palette.paper,
          onSurface: palette.ink,
        );

    final base = ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.paper,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
    );

    // JetBrains Mono is wider than the default face, so sizes run a step small.
    final mono = GoogleFonts.jetBrainsMonoTextTheme(base.textTheme);
    final textTheme = mono
        .copyWith(
          titleLarge: mono.titleLarge?.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
          bodyLarge: mono.bodyLarge?.copyWith(fontSize: 14, height: 1.5),
          bodyMedium: mono.bodyMedium?.copyWith(fontSize: 13),
          labelLarge: mono.labelLarge?.copyWith(fontSize: 12),
        )
        .apply(bodyColor: palette.ink, displayColor: palette.ink);

    return base.copyWith(
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      appBarTheme: base.appBarTheme.copyWith(
        titleTextStyle: textTheme.titleLarge,
      ),
      extensions: [palette],
    );
  }
}
