import 'package:flutter/material.dart';

class AppTheme {
  // ==========================================
  // WARDROBEWISE - OLIVE & BURGUNDY LUXURY
  // ==========================================

  // Primary Colours
  static const Color primary = Color(0xFF596447);
  static const Color primaryDark = Color(0xFF3F4934);

  // Burgundy Colours
  static const Color burgundy = Color(0xFF702D3C);
  static const Color burgundyDark = Color(0xFF54212D);
  static const Color burgundyLight = Color(0xFF8D4655);

  // Background Colours
  static const Color background = Color(0xFFFAF8F2);
  static const Color card = Color(0xFFFFFFFF);
  static const Color beige = Color(0xFFE9E2D5);

  // Accent Colours
  static const Color gold = Color(0xFFB69A70);

  // Text Colours
  static const Color text = Color(0xFF302B28);
  static const Color grey = Color(0xFF7A786D);

  // Compatibility with existing screens
  static const Color blush = beige;
  static const Color rose = burgundy;
  static const Color taupe = gold;

  // ==========================================
  // APP THEME
  // ==========================================

  static ThemeData theme = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: background,

    colorScheme: const ColorScheme.light(
      primary: primary,
      onPrimary: Colors.white,
      secondary: burgundy,
      onSecondary: Colors.white,
      tertiary: gold,
      surface: card,
      onSurface: text,
      error: burgundy,
    ),

    // AppBar
    appBarTheme: const AppBarTheme(
      backgroundColor: background,
      foregroundColor: text,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: text,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
      iconTheme: IconThemeData(color: text),
    ),

    // Typography
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        color: burgundy,
        fontSize: 30,
        fontWeight: FontWeight.bold,
      ),
      headlineMedium: TextStyle(
        color: primaryDark,
        fontSize: 24,
        fontWeight: FontWeight.bold,
      ),
      titleLarge: TextStyle(
        color: text,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
      titleMedium: TextStyle(
        color: text,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: TextStyle(color: text, fontSize: 16),
      bodyMedium: TextStyle(color: grey, fontSize: 14),
    ),

    // Primary Buttons: Olive
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: beige,
        disabledForegroundColor: grey,
        elevation: 1,
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),

    // Secondary Buttons: Burgundy
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: burgundy,
        side: const BorderSide(color: burgundy, width: 1.3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),

    // Text Buttons
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: burgundy),
    ),

    // Input Fields
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      labelStyle: const TextStyle(color: primary),
      hintStyle: const TextStyle(color: grey),
      prefixIconColor: primary,
      suffixIconColor: burgundy,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: beige),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: beige),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: burgundy, width: 1.8),
      ),
    ),

    // Cards
    cardTheme: CardThemeData(
      color: card,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: beige),
      ),
    ),

    // Chips
    chipTheme: ChipThemeData(
      backgroundColor: beige,
      selectedColor: burgundy,
      labelStyle: const TextStyle(color: text),
      secondaryLabelStyle: const TextStyle(color: Colors.white),
      checkmarkColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),

    // Bottom Navigation
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: primaryDark,
      selectedItemColor: Colors.white,
      unselectedItemColor: Color(0xFFD8D5C9),
      type: BottomNavigationBarType.fixed,
      elevation: 10,
      selectedLabelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
      unselectedLabelStyle: TextStyle(fontSize: 11),
    ),

    // Snackbars
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: burgundy,
      contentTextStyle: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w500,
      ),
    ),

    // Floating Action Button
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: burgundy,
      foregroundColor: Colors.white,
    ),

    // Icons
    iconTheme: const IconThemeData(color: primary),

    dividerColor: beige,
  );
}
