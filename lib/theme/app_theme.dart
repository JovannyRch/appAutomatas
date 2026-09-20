import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Material 3 theme built from [AppColors]. `MaterialApp` follows
/// [ThemeMode.system] — no manual light/dark toggle is offered.
class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.orange,
      brightness: brightness,
    );
    final base = ThemeData(colorScheme: colorScheme, brightness: brightness);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.navyDark,
      textTheme: base.textTheme.apply(fontFamily: 'Source Sans Pro').copyWith(
            displayLarge: base.textTheme.displayLarge
                ?.copyWith(fontFamily: 'Pacifico'),
            displayMedium: base.textTheme.displayMedium
                ?.copyWith(fontFamily: 'Pacifico'),
          ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
      ),
    );
  }
}
