import 'package:flutter/material.dart';

ThemeData darkMode = ThemeData(
  brightness: Brightness.dark,
  useMaterial3: true,

  colorScheme: const ColorScheme.dark(
    // Background principali
    surface: Color(0xFF0E0E11),        // background principale
    secondary: Color(0xFF16161A),      // card / container
    tertiary: Color(0xFF1F1F25),       // elementi elevati

    // Colore brand / accento
    primary: Color(0xFF9A9AFF),        // accento soft (blu/viola)
    inversePrimary: Color(0xFFE6E6EB), // testo forte su dark

    // Extra utili
    outline: Color(0xFF2A2A32),
    error: Color(0xFFFF6B6B),
  ),

  scaffoldBackgroundColor: const Color(0xFF0E0E11),

  cardTheme: CardTheme(
    color: const Color(0xFF16161A),
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    ),
  ),

  dividerTheme: const DividerThemeData(
    color: Color(0xFF2A2A32),
    thickness: 1,
  ),

  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xFF0E0E11),
    elevation: 0,
    foregroundColor: Color(0xFFE6E6EB),
  ),

  iconTheme: const IconThemeData(
    color: Color(0xFFB5B5C5),
  ),

  textTheme: const TextTheme(
    bodyLarge: TextStyle(color: Color(0xFFE6E6EB)),
    bodyMedium: TextStyle(color: Color(0xFFB5B5C5)),
    bodySmall: TextStyle(color: Color(0xFF8A8A9E)),
    titleLarge: TextStyle(
      color: Color(0xFFE6E6EB),
      fontWeight: FontWeight.bold,
    ),
  ),

  floatingActionButtonTheme: const FloatingActionButtonThemeData(
    backgroundColor: Color(0xFF9A9AFF),
    foregroundColor: Colors.black,
  ),

  switchTheme: SwitchThemeData(
    thumbColor: WidgetStateProperty.all(const Color(0xFF9A9AFF)),
    trackColor: WidgetStateProperty.all(
      const Color(0xFF9A9AFF).withOpacity(0.3),
    ),
  ),
);
