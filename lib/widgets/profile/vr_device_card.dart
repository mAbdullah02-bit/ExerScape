import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/app_config.dart';
import '../../core/app_dimens.dart';
import '../../core/formatters.dart';
import '../../models/vr_device.dart';
import '../common/app_card.dart';

/// Shows the linked Meta Quest headset and when it last synced.
class VrDeviceCard extends StatelessWidget {
  final VrDevice? device;
  final VoidCallback? onTap;

  const VrDeviceCard({super.key, required this.device, this.onTap});

  @override
  Widget build(BuildContext context) {
    final d = device;
    final online = d?.isOnline(AppConfig.deviceOnlineWindow) ?? false;
    final linked = d != null;
    final statusColor = online
        ? AppColors.successGreen
        : linked
            ? AppColors.accent
            : AppColors.textFaint;
    final status = !linked
        ? 'No headset linked yet'
        : online
            ? 'Online • synced ${Formatters.relative(d.lastSyncAt!)}'
            : d.lastSyncAt != null
                ? 'Last synced ${Formatters.relative(d.lastSyncAt!)}'
                : 'Linked';

    return AppCard(
      radius: AppDimens.radiusMd,
      borderColor:
          online ? AppColors.successGreen.withValues(alpha: 0.3) : null,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.vrpano_rounded, color: statusColor, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d?.name ?? 'Meta Quest 2',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                          color: statusColor, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        status,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                if ((d?.pendingUploads ?? 0) > 0)
                  Text('${d!.pendingUploads} ride(s) waiting to upload',
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 11)),
              ],
            ),
          ),
          const Icon(Icons.info_outline_rounded,
              size: 18, color: AppColors.textFaint),
        ],
      ),
    );
  }
}
