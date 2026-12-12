import 'package:flutter/material.dart';

class AppColors {
  // StyledKloset: Ink & Orchid
  static const ink = Color(0xFF211D23);
  static const muted = Color(0xFF827982);
  static const paper = Color(0xFFF7F5F7);
  static const white = Color(0xFFFFFFFF);
  static const plum = Color(0xFF6E3D65);
  static const plumDark = Color(0xFF4B2946);
  static const orchid = Color(0xFFB58AA9);
  static const line = Color(0xFFE4DDE5);
  static const paleOrchid = Color(0xFFF0EAF2);
  static const palePlum = Color(0xFFF3EAF1);
  static const sand = Color(0xFFECE7EC);
  static const charcoal = Color(0xFF211D23);

  // Compatibility aliases for existing screens.
  static const olive = orchid;
  static const oliveDark = plumDark;
  static const terracotta = plum;
  static const paleOlive = paleOrchid;
  static const paleTerracotta = palePlum;
}

class AppTheme {
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.paper,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.plum,
      brightness: Brightness.light,
      surface: AppColors.paper,
      primary: AppColors.plum,
      secondary: AppColors.orchid,
      onSurface: AppColors.ink,
    ),
    fontFamily: 'Arial',
    visualDensity: VisualDensity.standard,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.paper,
      foregroundColor: AppColors.ink,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleSpacing: 20,
    ),
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        fontSize: 32,
        height: 1.08,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.2,
        color: AppColors.ink,
      ),
      headlineMedium: TextStyle(
        fontSize: 25,
        height: 1.12,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.7,
        color: AppColors.ink,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: AppColors.ink,
      ),
      bodyMedium: TextStyle(fontSize: 13, height: 1.45, color: AppColors.ink),
      bodySmall: TextStyle(fontSize: 11, height: 1.4, color: AppColors.muted),
    ),
    cardTheme: CardThemeData(
      color: AppColors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.plum,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 49),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.plum,
        minimumSize: const Size(0, 47),
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 12),
        side: const BorderSide(color: AppColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.white,
      labelStyle: const TextStyle(color: AppColors.muted, fontSize: 13),
      hintStyle: const TextStyle(color: AppColors.muted, fontSize: 12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: AppColors.plum, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.white,
      selectedColor: AppColors.plum,
      side: const BorderSide(color: AppColors.line),
      labelStyle: const TextStyle(fontSize: 12),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.line,
      thickness: 1,
      space: 1,
    ),
  );
}
