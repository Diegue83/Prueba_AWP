import 'package:flutter/material.dart';

class Tema {
  const Tema._();

  static const Color _azulCorporativo = Color(0xFF004481);
  static const Color _azulAccion = Color(0xFF1464A5);

  static ThemeData claro() => _construir(
    ColorScheme.fromSeed(seedColor: _azulCorporativo).copyWith(
      primary: _azulCorporativo,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFDCEBFA),
      onPrimaryContainer: const Color(0xFF003B71),
      secondary: _azulAccion,
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFE7F2FC),
      onSecondaryContainer: const Color(0xFF003B71),
      surface: const Color(0xFFFFFFFF),
      surfaceContainerLow: const Color(0xFFF4F7FA),
    ),
  );

  static ThemeData oscuro() => _construir(
    ColorScheme.fromSeed(
      seedColor: _azulCorporativo,
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFF7AB8F5),
      onPrimary: const Color(0xFF003258),
      secondary: const Color(0xFF90C7FF),
      onSecondary: const Color(0xFF003258),
    ),
  );

  static ThemeData _construir(ColorScheme colores) {
    final base = ThemeData(colorScheme: colores, useMaterial3: true);
    final redondeo = BorderRadius.circular(18);
    final texto = base.textTheme.copyWith(
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    );
    return base.copyWith(
      textTheme: texto,
      scaffoldBackgroundColor: colores.surfaceContainerLow,
      appBarTheme: AppBarTheme(
        backgroundColor: colores.primary,
        foregroundColor: colores.onPrimary,
        centerTitle: true,
        toolbarHeight: 64,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: texto.titleLarge?.copyWith(
          color: colores.onPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shadowColor: colores.shadow.withValues(alpha: 0.25),
        color: colores.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: redondeo),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colores.surfaceContainerHighest.withValues(alpha: 0.6),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colores.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colores.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colores.error, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 50),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 50),
          shape: const StadiumBorder(),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(shape: const StadiumBorder()),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colores.surface,
        indicatorColor: colores.primaryContainer,
        elevation: 3,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colores.surface,
        indicatorColor: colores.primaryContainer,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerTheme: DividerThemeData(
        color: colores.outlineVariant.withValues(alpha: 0.6),
      ),
    );
  }
}
