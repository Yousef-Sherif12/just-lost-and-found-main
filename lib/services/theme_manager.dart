import 'package:flutter/material.dart';

class ThemeManager {
  // Brand Identity Palette
  // Primary Brand Color (Headers, AppBars, Main Text, Active Navigation): #0D2B49
  static const Color primary = Color(0xFF0D2B49);

  // Secondary / Accent Color (Primary Buttons, CTAs, Floating Action Buttons, Highlights): #009B8D
  static const Color secondary = Color(0xFF009B8D);

  // Secondary Dark Variant (Button Hover/Pressed states, Badges, Secondary Icons): #008577
  static const Color secondaryDark = Color(0xFF008577);

  // Gradient / Surface Accent (Cards accents, Banners)
  // Linear gradient from #0D2B49 to #13486E
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0D2B49), Color(0xFF13486E)],
  );

  // Teal gradient from #009B8D to #007377
  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF009B8D), Color(0xFF007377)],
  );

  // Muted / Subtitle Text & Borders: #4A5D73
  static const Color mutedText = Color(0xFF4A5D73);

  // Soft Highlight / Dividers / Chips background: #64A6E8
  static const Color softHighlight = Color(0xFF64A6E8);

  // Background / Surface: #F4F7FA (Light mode) / #FFFFFF (Cards)
  static const Color backgroundLight = Color(0xFFF4F7FA);
  static const Color cardLight = Color(0xFFFFFFFF);

  // Dark Mode Palette
  static const Color darkBackground = Color(0xFF081829);
  static const Color darkCard = Color(0xFF0F2C47);

  // Semantic Status Colors
  static const Color errorRed = Color(0xFFDC2626);
  static const Color successGreen = Color(0xFF16A34A);

  // Backward-compatibility Aliases for existing codebase references
  static const Color primaryBlue = primary;
  static const Color primaryYellow = secondary;
  static const Color backgroundGrey = backgroundLight;

  static const TextTheme _lightTextTheme = TextTheme(
    displayLarge: TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.bold,
      color: primary,
    ),
    titleLarge: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.bold,
      color: primary,
    ),
    titleMedium: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: primary,
    ),
    titleSmall: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.bold,
      color: primary,
    ),
    bodyLarge: TextStyle(fontSize: 16, color: primary),
    bodyMedium: TextStyle(fontSize: 14, color: primary, height: 1.4),
    bodySmall: TextStyle(fontSize: 12, color: mutedText),
    labelLarge: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.bold,
      color: Colors.white,
    ),
  );

  static const TextTheme _darkTextTheme = TextTheme(
    displayLarge: TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.bold,
      color: Colors.white,
    ),
    titleLarge: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.bold,
      color: Colors.white,
    ),
    titleMedium: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: Colors.white,
    ),
    titleSmall: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.bold,
      color: Colors.white,
    ),
    bodyLarge: TextStyle(fontSize: 16, color: Colors.white),
    bodyMedium: TextStyle(fontSize: 14, color: Colors.white, height: 1.4),
    bodySmall: TextStyle(fontSize: 12, color: Color(0xFF88A0BC)),
    labelLarge: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.bold,
      color: Colors.white,
    ),
  );

  static ThemeData get lightTheme {
    return ThemeData(
      popupMenuTheme: const PopupMenuThemeData(color: Colors.white),
      brightness: Brightness.light,
      primaryColor: primary,
      scaffoldBackgroundColor: backgroundLight,
      cardColor: cardLight,
      navigationBarTheme: const NavigationBarThemeData(backgroundColor: Colors.white),
      textTheme: _lightTextTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: primary,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: secondary,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: secondary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 15),
          textStyle: _lightTextTheme.labelLarge,
        ),
      ),
      dividerColor: const Color(0xFF64A6E8).withOpacity(0.35),
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.light,
        primary: primary,
        secondary: secondary,
        surface: cardLight,
        onSurface: primary,
        outline: mutedText,
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      popupMenuTheme: const PopupMenuThemeData(color: darkCard),
      brightness: Brightness.dark,
      primaryColor: secondary,
      scaffoldBackgroundColor: darkBackground,
      cardColor: darkCard,
      navigationBarTheme: const NavigationBarThemeData(backgroundColor: darkCard),
      textTheme: _darkTextTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: darkCard,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: secondary,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: secondary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 15),
          textStyle: _darkTextTheme.labelLarge,
        ),
      ),
      dividerColor: const Color(0xFF1E3A5F),
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.dark,
        primary: secondary,
        secondary: softHighlight,
        surface: darkBackground,
        surfaceContainerHighest: darkCard,
      ),
    );
  }
}
