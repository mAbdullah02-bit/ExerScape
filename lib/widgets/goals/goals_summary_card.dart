import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/app_text_styles.dart';
import '../common/app_card.dart';

/// "2 of 3 goals hit" hero card on the Goals screen.
class GoalsSummaryCard extends StatelessWidget {
  final int achieved;
  final int total;

  const GoalsSummaryCard(
      {super.key, required this.achieved, required this.total});

  @override
  Widget build(BuildContext context) {
    final message = total == 0
        ? 'Create a goal to start tracking.'
        : achieved == total
            ? 'Outstanding! All goals achieved!'
            : 'Keep pushing — you\'re almost there!';
    return AppCard.hero(
      radius: 20,
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.emoji_events_rounded,
                color: AppColors.accent, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$achieved of $total goals hit',
                    style: AppTextStyles.heroTitle.copyWith(fontSize: 18)),
                const SizedBox(height: 4),
                Text(message, style: AppTextStyles.body.copyWith(fontSize: 12)),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0 : achieved / total,
                    backgroundColor: AppColors.chartTrack,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(AppColors.accent),
                    minHeight: 6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
