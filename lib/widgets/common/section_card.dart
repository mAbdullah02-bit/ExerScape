import 'package:flutter/material.dart';
import '../../core/app_text_styles.dart';
import '../../core/app_dimens.dart';
import 'app_card.dart';

/// A card with a title row (title + optional subtitle / trailing) and content.
class SectionCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final double gap;

  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
    this.gap = 14,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: AppTextStyles.cardTitle)),
              if (subtitle != null)
                Text(subtitle!, style: AppTextStyles.captionFaint),
              if (trailing != null) ...[
                const SizedBox(width: AppDimens.itemGap),
                trailing!,
              ],
            ],
          ),
          SizedBox(height: gap),
          child,
        ],
      ),
    );
  }
}
