import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../models/workout_session.dart';
import '../../providers/app_provider.dart';

/// "📏 18.6 km   ⏱ 42:18" row used on session cards.
class SessionMetaRow extends StatelessWidget {
  final WorkoutSession session;
  final double fontSize;

  const SessionMetaRow({super.key, required this.session, this.fontSize = 13});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final style = TextStyle(color: AppColors.textMuted, fontSize: fontSize);
    final iconSize = fontSize;
    return Wrap(
      spacing: 10,
      runSpacing: 2,
      children: [
        _item(Icons.straighten_rounded,
            provider.formatDistance(session.distanceKm), style, iconSize),
        _item(Icons.timer_outlined, session.durationFormatted, style, iconSize),
        _item(Icons.speed_rounded, provider.formatSpeed(session.avgSpeedKmh),
            style, iconSize),
      ],
    );
  }

  Widget _item(IconData icon, String text, TextStyle style, double size) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: size, color: AppColors.textMuted),
          const SizedBox(width: 3),
          Flexible(
            child: Text(text,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
          ),
        ],
      );
}
