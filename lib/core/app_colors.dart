import 'package:flutter/material.dart';
import '../models/body_metrics.dart';
import '../models/workout_session.dart';

/// ExerScape Design System Color Tokens
/// All colors extracted from the Figma Make prototype
class AppColors {
  AppColors._();

  // === Backgrounds ===
  static const Color background = Color(0xFF0B1120);
  static const Color cardSurface = Color(0xFF1B2745);
  static const Color cardSecondary = Color(0xFF243552);
  static const Color cardTertiary = Color(0xFF1F2F51);

  // === Brand / Accent ===
  static const Color accent = Color(0xFFFF8A35);
  static const Color accentDeep = Color(0xFFFF6A00);
  static const Color accentSoft = Color(0x24FF8A35);
  static const Color accentBorder = Color(0x2BFF8A35);

  // === Text ===
  static const Color textPrimary = Color(0xFFE8EEF7);
  static const Color textMuted = Color(0xFF9AA9BE);
  static const Color textFaint = Color(0xFF6D7D95);
  static const Color onAccent = Colors.white;

  // === Borders & Dividers ===
  static const Color border = Color(0x1F9AA9BE);
  static const Color borderLight = Color(0x0D9AA9BE);

  // === Intensity Zones ===
  static const Color intensityLow = Color(0xFF60A5FA);
  static const Color intensityMedium = Color(0xFFFF8A35);
  static const Color intensityHigh = Color(0xFFEF5B5B);

  static const Color intensityLowSoft = Color(0x1A60A5FA);
  static const Color intensityMediumSoft = Color(0x1AFF8A35);
  static const Color intensityHighSoft = Color(0x1AEF5B5B);

  // === Chart / UI ===
  static const Color chartGrid = Color(0x219AA9BE);
  static const Color chartTrack = Color(0xFF2A3852);
  static const Color successGreen = Color(0xFF34D399);
  static const Color successGreenSoft = Color(0x1A34D399);

  // === Hero Card Gradient ===
  static const List<Color> heroCardGradient = [
    Color(0xFF1F2F51),
    Color(0xFF19243F),
    Color(0xFF172139),
  ];

  // === Brand logo gradient ===
  static const List<Color> brandGradient = [accent, accentDeep];

  // === Avatar gradients (index = UserProfile.avatarStyle) ===
  static const List<List<Color>> avatarGradients = [
    [Color(0xFF3B5FCC), Color(0xFF2A4BAA)],
    [Color(0xFF8B5CF6), Color(0xFF5B21B6)],
    [Color(0xFF0EA5A4), Color(0xFF0F766E)],
    [Color(0xFFF97316), Color(0xFFC2410C)],
  ];

  static List<Color> avatarGradient(int style) =>
      avatarGradients[style.clamp(0, avatarGradients.length - 1)];

  // === Zone colors list (ordered) ===
  static const List<Color> intensityColors = [
    intensityLow,
    intensityMedium,
    intensityHigh,
  ];

  /// Color for a BMI category.
  static Color bmi(BmiCategory c) => switch (c) {
        BmiCategory.underweight => intensityLow,
        BmiCategory.normal => successGreen,
        BmiCategory.overweight => accent,
        BmiCategory.obese => intensityHigh,
      };

  /// Solid color for an ML intensity zone.
  static Color intensity(IntensityLevel level) => switch (level) {
        IntensityLevel.low => intensityLow,
        IntensityLevel.medium => intensityMedium,
        IntensityLevel.high => intensityHigh,
      };
}

/// UI color for a session's dominant ML intensity (kept out of the pure-Dart
/// model so models can be shared with the CLI simulator).
extension WorkoutSessionColors on WorkoutSession {
  Color get intensityColor => AppColors.intensity(dominantIntensity);
}
