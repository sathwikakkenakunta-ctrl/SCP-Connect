import 'package:flutter/material.dart';

class AppTheme {
  // Modern Premium Color System
  static const Color darkBackground = Color(0xFF0F172A);
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color darkSecondary = Color(0xFF334155);
  static const Color primaryBlue = Color(0xFF3B82F6);
  static const Color accentCyan = Color(0xFF06B6D4);
  static const Color greenAction = Color(0xFF10B981);
  static const Color textWhite = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFCBD5E1);
  static const Color lightBackground = Color(0xFFF1F5F9);

  // Legacy colors (kept for compatibility)
  static const Color powderBlue = Color(0xFF89CFF0);
  static const Color powderBlueDark = Color(0xFF6CB4EE);

  static ThemeData lightTheme({String? fontFamily}) {
    return _buildTheme(
      brightness: Brightness.light,
      fontFamily: fontFamily,
      scaffoldBackground: lightBackground,
      surface: const Color(0xFFFFFFFF),
      appBarBackground: const Color(0xFFFFFFFF),
      primaryColor: primaryBlue,
      textColor: Colors.black87,
      mutedTextColor: Colors.black54,
    );
  }

  static ThemeData darkTheme({String? fontFamily}) {
    return _buildTheme(
      brightness: Brightness.dark,
      fontFamily: fontFamily,
      scaffoldBackground: darkBackground,
      surface: darkSurface,
      appBarBackground: darkSurface,
      primaryColor: primaryBlue,
      textColor: textWhite,
      mutedTextColor: textSecondary,
    );
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color scaffoldBackground,
    required Color surface,
    required Color appBarBackground,
    required Color primaryColor,
    required Color textColor,
    required Color mutedTextColor,
    String? fontFamily,
  }) {
    final isDark = brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: primaryColor,
        onPrimary: textWhite,
        secondary: accentCyan,
        onSecondary: textWhite,
        tertiary: greenAction,
        onTertiary: textWhite,
        error: Colors.red,
        onError: textWhite,
        surface: surface,
        onSurface: textColor,
        surfaceContainerHighest: isDark ? darkSecondary : Color(0xFFF1F5F9),
        onSurfaceVariant: mutedTextColor,
        outline: isDark ? Color(0xFF64748B) : Color(0xFFCBD5E1),
        outlineVariant: isDark ? Color(0xFF475569) : Color(0xFFE2E8F0),
        scrim: Colors.black,
        inverseSurface: isDark ? textWhite : const Color(0xFF020617),
        onInverseSurface: isDark ? const Color(0xFF020617) : textWhite,
        inversePrimary: primaryColor,
        shadow: Colors.black.withAlpha(0x33),
      ),
      scaffoldBackgroundColor: scaffoldBackground,
      primaryColor: primaryColor,
      appBarTheme: AppBarTheme(
        backgroundColor: appBarBackground,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: textColor),
        titleTextStyle: TextStyle(
          color: textColor,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          fontFamily: fontFamily,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: primaryColor,
        unselectedItemColor: mutedTextColor,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 1,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),
      textTheme: TextTheme(
        displayLarge: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
        displayMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
        headlineLarge: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
        headlineMedium: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
        headlineSmall: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: textColor,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: mutedTextColor,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: mutedTextColor,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? darkSecondary.withAlpha(0xDD)
            : const Color(0xFFFFFFFF),
        hintStyle: TextStyle(color: mutedTextColor),
        prefixIconColor: primaryColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDark ? Color(0xFF475569) : Color(0xFFE2E8F0),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDark ? Color(0xFF475569) : Color(0xFFE2E8F0),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primaryColor, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: textWhite,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          side: BorderSide(color: primaryColor, width: 1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}
