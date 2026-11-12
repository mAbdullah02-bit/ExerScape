import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';

/// Rounded-square icon button (back, notifications, calendar...).
/// [badgeCount] > 0 shows an accent dot.
class SquareIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;
  final int badgeCount;
  final bool active;
  final String? tooltip;

  const SquareIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.size = AppDimens.iconButton,
    this.iconSize = 18,
    this.badgeCount = 0,
    this.active = false,
    this.tooltip,
  });

  /// Back button that pops the current route.
  factory SquareIconButton.back(BuildContext context, {double size = 36}) =>
      SquareIconButton(
        icon: Icons.arrow_back_ios_new_rounded,
        size: size,
        iconSize: 16,
        tooltip: 'Back',
        onTap: () => Navigator.of(context).maybePop(),
      );

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: active ? AppColors.accentSoft : AppColors.cardSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radiusSm),
        side: BorderSide(
            color: active ? AppColors.accentBorder : AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimens.radiusSm),
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon,
                  color: active ? AppColors.accent : AppColors.textMuted,
                  size: iconSize),
              if (badgeCount > 0)
                Positioned(
                  top: size * 0.2,
                  right: size * 0.2,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}
