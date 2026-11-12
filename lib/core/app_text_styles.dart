import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Central text styles. Font family (Inter) comes from the theme, so these
/// only set size / weight / color.
class AppTextStyles {
  AppTextStyles._();

  // === Headlines ===
  static const TextStyle display = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 30,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
  );

  static const TextStyle pageTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
  );

  static const TextStyle heroTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
  );

  static const TextStyle sheetTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 20,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle sectionTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle cardTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle itemTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );

  // === Body ===
  static const TextStyle body = TextStyle(
    color: AppColors.textMuted,
    fontSize: 13,
  );

  static const TextStyle bodyLarge = TextStyle(
    color: AppColors.textMuted,
    fontSize: 15,
  );

  static const TextStyle bodyPrimary = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 14,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle caption = TextStyle(
    color: AppColors.textMuted,
    fontSize: 11,
  );

  static const TextStyle captionFaint = TextStyle(
    color: AppColors.textFaint,
    fontSize: 11,
  );

  static const TextStyle fieldLabel = TextStyle(
    color: AppColors.textMuted,
    fontSize: 13,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle overline = TextStyle(
    color: AppColors.accent,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.2,
  );

  static const TextStyle link = TextStyle(
    color: AppColors.accent,
    fontSize: 13,
    fontWeight: FontWeight.w600,
  );

  // === Numbers ===
  static const TextStyle statValue = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 16,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle metricLarge = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
  );

  static const TextStyle metricHero = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 36,
    fontWeight: FontWeight.w700,
    letterSpacing: -1,
  );
}
