import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import 'app_card.dart';

/// A card with evenly spaced stats separated by vertical dividers.
class StatStrip extends StatelessWidget {
  final List<Widget> children;
  final double dividerHeight;

  const StatStrip({super.key, required this.children, this.dividerHeight = 36});

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        items.add(Container(
            width: 1, height: dividerHeight, color: AppColors.border));
      }
      items.add(Expanded(child: children[i]));
    }
    return AppCard(
      radius: AppDimens.radiusMd,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      child: Row(children: items),
    );
  }
}
