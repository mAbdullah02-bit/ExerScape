import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';

/// Red inline error box shown above form buttons.
class FormErrorBanner extends StatelessWidget {
  final String? message;
  const FormErrorBanner({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.intensityHighSoft,
        borderRadius: BorderRadius.circular(AppDimens.radiusSm),
        border:
            Border.all(color: AppColors.intensityHigh.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppColors.intensityHigh, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message!,
                style: const TextStyle(
                    color: AppColors.intensityHigh, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
