import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/app_strings.dart';
import '../../core/app_text_styles.dart';
import '../../widgets/auth/brand_logo.dart';

/// Shown while Firebase restores the auth session. The router redirects away
/// automatically once the auth state is known.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandLogo(size: 72, showName: false),
            SizedBox(height: 20),
            Text(AppStrings.appName, style: AppTextStyles.display),
            SizedBox(height: 6),
            Text(AppStrings.tagline, style: AppTextStyles.body),
            SizedBox(height: 32),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: AppColors.accent),
            ),
          ],
        ),
      ),
    );
  }
}
