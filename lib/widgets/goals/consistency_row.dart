import 'package:flutter/material.dart';
import '../../core/app_colors.dart';

/// Mon–Sun circles: check for days with a ride, dash otherwise.
class ConsistencyRow extends StatelessWidget {
  final List<bool> activeDays;
  final int todayIndex;

  const ConsistencyRow(
      {super.key, required this.activeDays, required this.todayIndex});

  static const _labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: List.generate(7, (i) {
        final done = i < activeDays.length && activeDays[i];
        final isToday = i == todayIndex;
        return Column(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: done ? AppColors.accentSoft : AppColors.cardSecondary,
                shape: BoxShape.circle,
                border: Border.all(
                  color: done
                      ? AppColors.accent.withValues(alpha: 0.4)
                      : isToday
                          ? AppColors.textFaint
                          : AppColors.border,
                ),
              ),
              child: Icon(
                done ? Icons.check_rounded : Icons.remove_rounded,
                color: done ? AppColors.accent : AppColors.textFaint,
                size: 18,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _labels[i],
              style: TextStyle(
                color: isToday ? AppColors.textPrimary : AppColors.textFaint,
                fontSize: 11,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        );
      }),
    );
  }
}
