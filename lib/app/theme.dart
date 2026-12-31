import 'package:flutter/material.dart';

class AppColors {
  static const accent = Color(0xFF2A78D6);
  static const accentDark = Color(0xFF3987E5);
  static const good = Color(0xFF0CA30C);
  static const warning = Color(0xFFFAB219);
  static const serious = Color(0xFFEC835A);
  static const critical = Color(0xFFD03B3B);

  static const lightPage = Color(0xFFF3F3F1);
  static const lightSurface = Color(0xFFFCFCFB);
  static const lightText = Color(0xFF0B0B0B);
  static const lightMuted = Color(0xFF5F5E5A);
  static const lightLine = Color(0xFFE1E0D9);

  static const darkPage = Color(0xFF0D0D0D);
  static const darkSurface = Color(0xFF1A1A19);
  static const darkText = Color(0xFFFFFFFF);
  static const darkMuted = Color(0xFFB4B2A9);
  static const darkLine = Color(0xFF2C2C2A);
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final bg = dark ? AppColors.darkPage : AppColors.lightPage;
  final surface = dark ? AppColors.darkSurface : AppColors.lightSurface;
  final text = dark ? AppColors.darkText : AppColors.lightText;
  final muted = dark ? AppColors.darkMuted : AppColors.lightMuted;
  final line = dark ? AppColors.darkLine : AppColors.lightLine;
  final accent = dark ? AppColors.accentDark : AppColors.accent;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: accent,
    onPrimary: Colors.white,
    secondary: accent,
    onSecondary: Colors.white,
    error: AppColors.critical,
    onError: Colors.white,
    surface: surface,
    onSurface: text,
    outline: line,
    outlineVariant: line,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    cardColor: surface,
    dividerColor: line,
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(color: text, fontSize: 22, fontWeight: FontWeight.w700),
    ),
    textTheme: ThemeData(brightness: brightness).textTheme.apply(bodyColor: text, displayColor: text),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      labelStyle: TextStyle(color: muted, fontSize: 14),
      hintStyle: TextStyle(color: muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: accent, width: 1.5)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.critical)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.critical, width: 1.5)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: text,
        side: BorderSide(color: line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    ),
    chipTheme: ChipThemeData(
      side: BorderSide(color: line),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      labelStyle: TextStyle(color: text, fontSize: 13),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      backgroundColor: Colors.transparent,
      selectedColor: accent.withValues(alpha: 0.16),
      showCheckmark: false,
    ),
  );
}
