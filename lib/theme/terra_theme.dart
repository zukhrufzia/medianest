import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TerraTheme {
  // Brand Colors
  static const Color primaryGreen = Color(0xFF4A7C59);       // Forest Green
  static const Color backgroundCream = Color(0xFFFAF6F0);     // Warm Cream
  static const Color accentAmber = Color(0xFF705C30);         // Warm Amber
  
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color surfaceVariantCream = Color(0xFFF0ECE4); // Warm Neutral Gray/Cream
  static const Color surfaceBright = Color(0xFFFAF6F0);
  
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onSurfaceDark = Color(0xFF2E3230);
  static const Color onSurfaceVariant = Color(0xFF4A4E4A);
  
  static const Color outline = Color(0xFFC4C8BC);
  static const Color outlineVariant = Color(0xFFE4E0D8);
  static const Color errorRed = Color(0xFFB83230);
  static const Color primaryContainerLight = Color(0xFFD8F0DE);
  static const Color secondaryContainer = Color(0xFFF0E8DB);
  static const Color tertiaryContainer = Color(0xFFD8F0DE);

  // Soft shadows - prefer tonal separation but add soft green/earthy shadows
  static List<BoxShadow> softShadows = [
    const BoxShadow(
      color: Color(0x0F2E3230),
      blurRadius: 20,
      offset: Offset(0, 4),
    ),
  ];

  static List<BoxShadow> organicGreenGlow = [
    BoxShadow(
      color: primaryGreen.withOpacity(0.1),
      blurRadius: 20,
      offset: const Offset(0, 4),
    ),
  ];

  // Dark Theme Colors
  static const Color darkBackground = Color(0xFF1A1D1C);
  static const Color darkSurface = Color(0xFF252826);
  static const Color darkOnSurface = Color(0xFFE8E6E3);

  static ThemeData get themeData {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryGreen,
        primary: primaryGreen,
        background: backgroundCream,
        surface: surfaceWhite,
        onPrimary: onPrimary,
        onSurface: onSurfaceDark,
        error: errorRed,
      ),
      scaffoldBackgroundColor: backgroundCream,
      
      // Typography
      textTheme: TextTheme(
        displayLarge: GoogleFonts.literata(
          fontSize: 48,
          fontWeight: FontWeight.bold,
          height: 1.15,
          color: onSurfaceDark,
        ),
        headlineLarge: GoogleFonts.literata(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          height: 1.25,
          color: onSurfaceDark,
        ),
        headlineMedium: GoogleFonts.literata(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          height: 1.33,
          color: onSurfaceDark,
        ),
        titleLarge: GoogleFonts.literata(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: onSurfaceDark,
        ),
        bodyLarge: GoogleFonts.nunitoSans(
          fontSize: 18,
          height: 1.6,
          color: onSurfaceDark,
        ),
        bodyMedium: GoogleFonts.nunitoSans(
          fontSize: 16,
          height: 1.6,
          color: onSurfaceDark,
        ),
        bodySmall: GoogleFonts.nunitoSans(
          fontSize: 14,
          height: 1.5,
          color: onSurfaceVariant,
        ),
        labelLarge: GoogleFonts.nunitoSans(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.05,
          color: primaryGreen,
        ),
        labelSmall: GoogleFonts.nunitoSans(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: onSurfaceVariant,
        ),
      ),

      // Card Theme
      cardTheme: CardThemeData(
        color: surfaceWhite,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.0),
          side: const BorderSide(color: outlineVariant, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),

      // Input Decoration Theme
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceVariantCream,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.0),
          borderSide: const BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.0),
          borderSide: const BorderSide(color: outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.0),
          borderSide: const BorderSide(color: primaryGreen, width: 1.5),
        ),
        labelStyle: GoogleFonts.nunitoSans(color: onSurfaceVariant),
        hintStyle: GoogleFonts.nunitoSans(color: onSurfaceVariant.withOpacity(0.6)),
      ),

      // Button Theme
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryGreen,
          foregroundColor: onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
          textStyle: GoogleFonts.nunitoSans(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryGreen,
          side: const BorderSide(color: primaryGreen, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
          textStyle: GoogleFonts.nunitoSans(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryGreen,
          textStyle: GoogleFonts.nunitoSans(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // Switch Theme
      switchTheme: SwitchThemeData(
        thumbColor: MaterialStateProperty.resolveWith<Color?>((states) {
          if (states.contains(MaterialState.selected)) {
            return surfaceWhite;
          }
          return onSurfaceVariant.withOpacity(0.5);
        }),
        trackColor: MaterialStateProperty.resolveWith<Color?>((states) {
          if (states.contains(MaterialState.selected)) {
            return primaryGreen;
          }
          return surfaceVariantCream;
        }),
      ),
    );
  }

  static ThemeData get darkThemeData {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryGreen,
        primary: primaryGreen,
        background: darkBackground,
        surface: darkSurface,
        onPrimary: onPrimary,
        onSurface: darkOnSurface,
        error: errorRed,
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: darkBackground,
      
      // Typography
      textTheme: TextTheme(
        displayLarge: GoogleFonts.literata(
          fontSize: 48,
          fontWeight: FontWeight.bold,
          height: 1.15,
          color: darkOnSurface,
        ),
        headlineLarge: GoogleFonts.literata(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          height: 1.25,
          color: darkOnSurface,
        ),
        headlineMedium: GoogleFonts.literata(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          height: 1.33,
          color: darkOnSurface,
        ),
        titleLarge: GoogleFonts.literata(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: darkOnSurface,
        ),
        bodyLarge: GoogleFonts.nunitoSans(
          fontSize: 18,
          height: 1.6,
          color: darkOnSurface,
        ),
        bodyMedium: GoogleFonts.nunitoSans(
          fontSize: 16,
          height: 1.6,
          color: darkOnSurface,
        ),
        bodySmall: GoogleFonts.nunitoSans(
          fontSize: 14,
          height: 1.5,
          color: darkOnSurface.withOpacity(0.7),
        ),
        labelLarge: GoogleFonts.nunitoSans(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.05,
          color: primaryGreen,
        ),
        labelSmall: GoogleFonts.nunitoSans(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: darkOnSurface.withOpacity(0.7),
        ),
      ),

      // Card Theme
      cardTheme: CardThemeData(
        color: darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.0),
          side: BorderSide(color: darkOnSurface.withOpacity(0.1), width: 1),
        ),
        margin: EdgeInsets.zero,
      ),

      // Input Decoration Theme
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.0),
          borderSide: BorderSide(color: darkOnSurface.withOpacity(0.3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.0),
          borderSide: BorderSide(color: darkOnSurface.withOpacity(0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.0),
          borderSide: const BorderSide(color: primaryGreen, width: 1.5),
        ),
        labelStyle: GoogleFonts.nunitoSans(color: darkOnSurface.withOpacity(0.7)),
        hintStyle: GoogleFonts.nunitoSans(color: darkOnSurface.withOpacity(0.5)),
      ),

      // Button Theme
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryGreen,
          foregroundColor: onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
          textStyle: GoogleFonts.nunitoSans(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryGreen,
          side: const BorderSide(color: primaryGreen, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
          textStyle: GoogleFonts.nunitoSans(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryGreen,
          textStyle: GoogleFonts.nunitoSans(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // Switch Theme
      switchTheme: SwitchThemeData(
        thumbColor: MaterialStateProperty.resolveWith<Color?>((states) {
          if (states.contains(MaterialState.selected)) {
            return surfaceWhite;
          }
          return darkOnSurface.withOpacity(0.5);
        }),
        trackColor: MaterialStateProperty.resolveWith<Color?>((states) {
          if (states.contains(MaterialState.selected)) {
            return primaryGreen;
          }
          return darkSurface;
        }),
      ),
    );
  }
}
