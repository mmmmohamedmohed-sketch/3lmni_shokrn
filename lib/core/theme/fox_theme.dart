import 'package:flutter/material.dart';

class FoxTheme {
  static const Color background = Color(0xFF0B0C10);
  static const Color surface = Color(0xFF14161D);
  static const Color cardColor = Color(0xFF1A1D26);
  static const Color foxOrange = Color(0xFFFF5500);
  static const Color foxAmber = Color(0xFFFF8C00);
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Colors.white70;

  static const LinearGradient foxGradient = LinearGradient(
    colors: [foxOrange, foxAmber],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );

  static ThemeData get darkTheme {
    return ThemeData.dark().copyWith(
      scaffoldBackgroundColor: background,
      primaryColor: foxOrange,
      colorScheme: const ColorScheme.dark(
        primary: foxOrange,
        secondary: foxAmber,
        surface: surface,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        elevation: 0,
        centerTitle: false,
      ),
    );
  }
}
