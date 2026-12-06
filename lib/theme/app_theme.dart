import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';

abstract final class AppTheme {
  static ThemeData build() {
    final scheme = ColorScheme.fromSeed(seedColor: AppConfig.accent).copyWith(
      primary: AppConfig.accent,
      onPrimary: Colors.white,
      surface: AppConfig.paper,
      onSurface: AppConfig.ink,
    );

    final base = ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: AppConfig.paper,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppConfig.paper,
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
        .apply(bodyColor: AppConfig.ink, displayColor: AppConfig.ink);

    return base.copyWith(
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      appBarTheme: base.appBarTheme.copyWith(
        titleTextStyle: textTheme.titleLarge,
      ),
    );
  }
}
