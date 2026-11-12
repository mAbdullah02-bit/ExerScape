import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../core/app_strings.dart';
import '../../core/formatters.dart';
import '../../providers/app_provider.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/icon_stat.dart';
import '../../widgets/common/loading_view.dart';
import '../../widgets/common/page_header.dart';
import '../../widgets/common/pill_label.dart';
import '../../widgets/common/segmented_tabs.dart';
import '../../widgets/common/square_icon_button.dart';
import '../../widgets/common/stat_strip.dart';
import '../../widgets/common/toggle_chip.dart';
import '../../widgets/session/session_card.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  Future<void> _pickRange(BuildContext context, AppProvider provider) async {
    final sessions = provider.allSessions;
    final now = DateTime.now();
    final first = sessions.isEmpty
        ? now.subtract(const Duration(days: 365))
        : sessions.last.dateTime;
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(first.year, first.month, first.day),
      lastDate: now,
      initialDateRange: provider.customRange,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppColors.accent,
            surface: AppColors.cardSurface,
          ),
        ),
        child: child!,
      ),
    );
    if (range != null) provider.setCustomRange(range);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final sessions = provider.filteredSessions;
    final lifetime = provider.lifetime;
    final range = provider.customRange;
    const pad = EdgeInsets.symmetric(horizontal: AppDimens.pagePadding);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(
              title: 'Workout history',
              subtitle: 'Your synced VR cycling sessions',
              trailing: SquareIconButton(
                icon: Icons.calendar_month_outlined,
                tooltip: 'Filter by date range',
                active: range != null,
                onTap: () => _pickRange(context, provider),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: pad,
              child: StatStrip(children: [
                IconStat(
                  icon: Icons.fitness_center_rounded,
                  value: '${lifetime.totalRides}',
                  label: 'Total sessions',
                ),
                IconStat(
                  icon: Icons.straighten_rounded,
                  value: provider.formatDistance(lifetime.totalDistanceKm),
                  label: 'Total distance',
                ),
              ]),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: pad,
              child: Row(
                children: [
                  // Scrolls horizontally on narrow phones instead of overflowing.
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: range != null
                          ? GestureDetector(
                              onTap: () => provider.setCustomRange(null),
                              child: PillLabel(
                                text:
                                    '${Formatters.shortDate(range.start)} – ${Formatters.shortDate(range.end)}  ✕',
                                fontSize: 12,
                              ),
                            )
                          : SegmentedTabs(
                              tabs: const ['All', 'Week', 'Month', 'Year'],
                              selected: provider.historyFilter,
                              onChanged: provider.setHistoryFilter,
                            ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ToggleChip(
                    label: 'High',
                    icon: Icons.local_fire_department_rounded,
                    selected: provider.showHighIntensityOnly,
                    onTap: provider.toggleHighIntensityFilter,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: provider.isLoading
                  ? const LoadingView()
                  : sessions.isEmpty
                      ? SingleChildScrollView(
                          child: EmptyState(
                            icon: Icons.history_rounded,
                            title: provider.hasSessions
                                ? AppStrings.noSessionsFiltered
                                : AppStrings.noSessionsTitle,
                            message: provider.hasSessions
                                ? null
                                : AppStrings.noSessionsBody,
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                              AppDimens.pagePadding,
                              0,
                              AppDimens.pagePadding,
                              20),
                          itemCount: sessions.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: AppDimens.itemGap),
                          itemBuilder: (context, i) =>
                              SessionCard(session: sessions[i]),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
