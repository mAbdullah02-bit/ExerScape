import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// ExerScape app theme — dark mode primary
class AppTheme {
  AppTheme._();

  static ThemeData get dark {
    final base = ThemeData.dark();
    final interText = GoogleFonts.interTextTheme(base.textTheme);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.accent,
        secondary: AppColors.accent,
        surface: AppColors.cardSurface,
        error: AppColors.intensityHigh,
      ),
      textTheme: interText.copyWith(
        displayLarge:
            interText.displayLarge?.copyWith(color: AppColors.textPrimary),
        displayMedium:
            interText.displayMedium?.copyWith(color: AppColors.textPrimary),
        displaySmall:
            interText.displaySmall?.copyWith(color: AppColors.textPrimary),
        headlineLarge: interText.headlineLarge?.copyWith(
            color: AppColors.textPrimary, fontWeight: FontWeight.w700),
        headlineMedium: interText.headlineMedium?.copyWith(
            color: AppColors.textPrimary, fontWeight: FontWeight.w600),
        headlineSmall: interText.headlineSmall?.copyWith(
            color: AppColors.textPrimary, fontWeight: FontWeight.w600),
        titleLarge: interText.titleLarge?.copyWith(
            color: AppColors.textPrimary, fontWeight: FontWeight.w600),
        titleMedium: interText.titleMedium?.copyWith(
            color: AppColors.textPrimary, fontWeight: FontWeight.w500),
        titleSmall: interText.titleSmall
            ?.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w500),
        bodyLarge: interText.bodyLarge?.copyWith(color: AppColors.textPrimary),
        bodyMedium: interText.bodyMedium?.copyWith(color: AppColors.textMuted),
        bodySmall: interText.bodySmall?.copyWith(color: AppColors.textFaint),
        labelLarge: interText.labelLarge?.copyWith(
            color: AppColors.textPrimary, fontWeight: FontWeight.w600),
        labelMedium:
            interText.labelMedium?.copyWith(color: AppColors.textMuted),
        labelSmall: interText.labelSmall?.copyWith(color: AppColors.textFaint),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: GoogleFonts.inter(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: const IconThemeData(color: AppColors.textMuted),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.cardSurface,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: AppColors.textFaint,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.cardSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
        ),
        hintStyle: GoogleFonts.inter(color: AppColors.textFaint),
        labelStyle: GoogleFonts.inter(color: AppColors.textMuted),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.white,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle:
              GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 15),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.accent,
          side: const BorderSide(color: AppColors.accent),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle:
              GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 15),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.cardSecondary,
        selectedColor: AppColors.accentSoft,
        labelStyle: GoogleFonts.inter(
            color: AppColors.textMuted,
            fontSize: 13,
            fontWeight: FontWeight.w500),
        secondaryLabelStyle: GoogleFonts.inter(
            color: AppColors.accent, fontSize: 13, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
        side: const BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
    );
  }
}
