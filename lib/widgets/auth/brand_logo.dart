import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/app_strings.dart';

/// Bike icon tile + "ExerScape" wordmark.
class BrandLogo extends StatelessWidget {
  final double size;
  final bool showName;

  const BrandLogo({super.key, this.size = 48, this.showName = true});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: AppColors.brandGradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(size * 0.29),
          ),
          child: Icon(Icons.directions_bike_rounded,
              color: Colors.white, size: size * 0.54),
        ),
        if (showName) ...[
          SizedBox(width: size * 0.25),
          Text(
            AppStrings.appName,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: size * 0.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ],
    );
  }
}
