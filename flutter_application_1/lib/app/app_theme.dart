import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData get theme {
    const ink = Color(0xFF161616);
    const offWhite = Color(0xFFF2EFE8);
    const softSurface = Color(0xFFFBF9F4);
    const softOutline = Color(0x22161616);

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: offWhite,
      colorScheme: const ColorScheme.light(
        primary: ink,
        secondary: ink,
        surface: softSurface,
        onPrimary: offWhite,
        onSecondary: offWhite,
        onSurface: ink,
        outline: softOutline,
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: ink,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          height: 1.12,
        ),
        titleMedium: TextStyle(
          color: ink,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: TextStyle(
          color: Color(0xFF3E3C39),
          height: 1.35,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.transparent,
        selectedItemColor: ink,
        unselectedItemColor: Color(0xFF6E6A65),
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}
