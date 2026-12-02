import 'package:flutter/material.dart';

class Tema {
  const Tema._();

  static const Color _azulAcero = Color(0xFF3E617F);
  static const Color _azulNoche = Color(0xFF253C54);

  static ThemeData claro() => _construir(
    ColorScheme.fromSeed(seedColor: _azulAcero).copyWith(
      brightness: Brightness.light,
      primary: _azulAcero,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFDCE6EE),
      onPrimaryContainer: _azulNoche,
      secondary: const Color(0xFF587894),
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFEDF2F6),
      onSecondaryContainer: _azulNoche,
      surface: Colors.white,
      surfaceContainerLow: const Color(0xFFF5F7F9),
      surfaceContainerHighest: const Color(0xFFEAF0F4),
      outline: const Color(0xFF8699AA),
      outlineVariant: const Color(0xFFD7E0E7),
      error: const Color(0xFFA63B48),
      errorContainer: const Color(0xFFFAECEE),
      onErrorContainer: const Color(0xFF762833),
    ),
  );

  static ThemeData oscuro() => _construir(
    ColorScheme.fromSeed(
      seedColor: _azulAcero,
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFF9DB8D0),
      onPrimary: const Color(0xFF172534),
      primaryContainer: const Color(0xFF30475A),
      onPrimaryContainer: const Color(0xFFE7F0F7),
      secondary: const Color(0xFFB2C7D9),
      onSecondary: const Color(0xFF1D3040),
      secondaryContainer: const Color(0xFF2C4152),
      onSecondaryContainer: const Color(0xFFE8F0F6),
      surface: const Color(0xFF1B2834),
      surfaceContainerLowest: const Color(0xFF101820),
      surfaceContainerLow: const Color(0xFF141F29),
      surfaceContainer: const Color(0xFF1B2834),
      surfaceContainerHigh: const Color(0xFF243543),
      surfaceContainerHighest: const Color(0xFF2B3D4B),
      outline: const Color(0xFF8A9AA8),
      outlineVariant: const Color(0xFF3A4B59),
      error: const Color(0xFFFFB4AB),
      errorContainer: const Color(0xFF5C2930),
      onErrorContainer: const Color(0xFFFFDAD6),
    ),
  );

  static ThemeData _construir(ColorScheme colores) {
    final base = ThemeData(colorScheme: colores, useMaterial3: true);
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
    final bordesControl = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(9),
    );
    return base.copyWith(
      textTheme: texto,
      scaffoldBackgroundColor: colores.surfaceContainerLow,
      appBarTheme: AppBarTheme(
        backgroundColor: colores.surface,
        foregroundColor: colores.onSurface,
        centerTitle: false,
        toolbarHeight: 60,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: texto.titleLarge?.copyWith(
          color: colores.onSurface,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colores.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: colores.outlineVariant),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colores.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colores.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colores.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colores.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colores.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colores.error, width: 2),
        ),
      ),
      searchBarTheme: SearchBarThemeData(
        backgroundColor: WidgetStatePropertyAll(colores.surface),
        elevation: const WidgetStatePropertyAll(0),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: colores.outlineVariant),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: bordesControl,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: bordesControl,
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
        side: BorderSide(color: colores.outlineVariant),
        selectedColor: colores.primaryContainer,
        labelStyle: TextStyle(color: colores.onSurface),
        secondaryLabelStyle: TextStyle(color: colores.onPrimaryContainer),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colores.surface,
        indicatorColor: colores.primaryContainer,
        elevation: 0,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colores.surface,
        indicatorColor: colores.primaryContainer,
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      dividerTheme: DividerThemeData(
        color: colores.outlineVariant.withValues(alpha: 0.8),
        thickness: 1,
      ),
    );
  }
}
