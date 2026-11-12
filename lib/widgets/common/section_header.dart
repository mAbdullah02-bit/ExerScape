import 'package:flutter/material.dart';
import '../../core/app_text_styles.dart';

/// "Latest workout ............ See all"
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.sectionTitle),
        ),
        if (actionLabel != null)
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(actionLabel!, style: AppTextStyles.link),
            ),
          ),
      ],
    );
  }
}
