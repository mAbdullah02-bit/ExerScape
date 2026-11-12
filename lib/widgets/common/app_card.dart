import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';

/// The standard ExerScape surface: card color, hairline border, rounded.
/// Pass [gradient] for hero cards, [onTap] to make it tappable.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Color? borderColor;
  final Gradient? gradient;
  final VoidCallback? onTap;
  final double? width;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppDimens.cardPadding),
    this.radius = AppDimens.radiusLg,
    this.color,
    this.borderColor,
    this.gradient,
    this.onTap,
    this.width = double.infinity,
  });

  /// Hero variant with the brand gradient and accent border.
  const AppCard.hero({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppDimens.heroPadding),
    this.radius = AppDimens.radiusXl,
    this.onTap,
    this.width = double.infinity,
  })  : color = null,
        borderColor = AppColors.accentBorder,
        gradient = const LinearGradient(
          begin: Alignment(0.0, -1.0),
          end: Alignment(1.0, 1.0),
          colors: AppColors.heroCardGradient,
        );

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    final card = Container(
      width: width,
      decoration: BoxDecoration(
        color: gradient == null ? (color ?? AppColors.cardSurface) : null,
        gradient: gradient,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor ?? AppColors.border),
      ),
      padding: padding,
      child: child,
    );
    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        child: card,
      ),
    );
  }
}
