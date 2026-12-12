import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/expressive_loading_screen.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../journal/data/journal_repository.dart';
import '../../settings/data/preferences_repository.dart';
import '../domain/analytics_calculator.dart';
import 'widgets/analytics_charts.dart';

enum _AnalyticsCategory {
  all('All', Icons.dashboard_outlined),
  sleep('Sleep', Icons.bedtime_outlined),
  energy('Activity & Energy', Icons.directions_walk_rounded),
  mood('Mood', Icons.mood_outlined),
  habits('Habits & Body', Icons.task_alt_rounded);

  const _AnalyticsCategory(this.label, this.icon);
  final String label;
  final IconData icon;
}

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  AnalyticsRange _range = AnalyticsRange.month;
  _AnalyticsCategory _category = _AnalyticsCategory.all;
  int _periodOffset = 0;

  void _changeRange(AnalyticsRange next) {
    setState(() {
      _range = next;
      _periodOffset = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final recordsAsync = ref.watch(allRecordsProvider);
    final habitsAsync = ref.watch(activeHabitsProvider);
    final prefs = ref.watch(userPreferencesProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
      ),
      body: recordsAsync.when(
        loading: () =>
            const ExpressiveLoadingView(label: 'Computing trends...'),
        error: (e, _) => Center(
          child: Padding(
            padding: AppSpacing.pagePadding,
            child: EmptyStateView(
              icon: Icons.error_outline_rounded,
              title: 'Unable to load analytics',
              message: e.toString(),
              actionLabel: 'Retry',
              onAction: () => ref.invalidate(allRecordsProvider),
            ),
          ),
        ),
        data: (records) {
          final habits = habitsAsync.valueOrNull ?? const <HabitDefinition>[];
          final snapshot = AnalyticsCalculator.compute(
            allRecords: records,
            activeHabits: habits,
            range: _range,
            periodOffset: _periodOffset,
          );

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
            children: [
              // Range selector
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<AnalyticsRange>(
                  showSelectedIcon: false,
                  segments: [
                    for (final r in AnalyticsRange.values)
                      ButtonSegment(value: r, label: Text(r.label)),
                  ],
                  selected: {_range},
                  onSelectionChanged: (s) => _changeRange(s.first),
                ),
              ),
              const SizedBox(height: 12),

              // Window navigation bar
              ExpressiveSurface(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                color: scheme.surfaceContainerHigh,
                child: Row(
                  children: [
                    IconButton.filledTonal(
                      onPressed: () => setState(() => _periodOffset -= 1),
                      tooltip: 'Previous period',
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            snapshot.rangeTitle,
                            style: AppTypography.tabular(
                              theme.textTheme.titleSmall?.copyWith(
                                color: scheme.onSurface,
                              ),
                            ),
                            textAlign: TextAlign.center,
                          ),
                          Text(
                            '${snapshot.loggedDaysCount} of ${snapshot.totalCalendarDays} days logged',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: _periodOffset >= 0
                          ? null
                          : () => setState(() => _periodOffset += 1),
                      tooltip: 'Next period',
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (records.isEmpty)
                EmptyStateView(
                  icon: Icons.insights_rounded,
                  title: 'No trends yet',
                  message:
                      'Your charts will appear automatically as you record daily entries. Unrecorded days are never counted as zero.',
                  actionLabel: 'Create first entry',
                  onAction: () => context.go('/journal'),
                )
              else if (snapshot.loggedDaysCount == 0)
                EmptyStateView(
                  icon: Icons.calendar_today_outlined,
                  title: 'No entries in this period',
                  message:
                      'Switch time ranges or step to another period to inspect your recorded history.',
                  actionLabel: _periodOffset != 0 ? 'Jump to current' : null,
                  onAction: _periodOffset != 0
                      ? () => setState(() => _periodOffset = 0)
                      : null,
                  compact: true,
                )
              else ...[
                // Summary grid
                _AnalyticsSummaryStrip(snapshot: snapshot),
                const SizedBox(height: 14),

                // Category focus filter chips for effortless scanning
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final cat in _AnalyticsCategory.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            selected: _category == cat,
                            showCheckmark: false,
                            avatar: Icon(cat.icon, size: 16),
                            label: Text(cat.label),
                            onSelected: (_) => setState(() => _category = cat),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Sleep chart
                if (_category == _AnalyticsCategory.all ||
                    _category == _AnalyticsCategory.sleep) ...[
                  SleepTrendChart(snapshot: snapshot),
                  const SizedBox(height: 14),
                ],

                // Activity & Energy charts
                if (_category == _AnalyticsCategory.all ||
                    _category == _AnalyticsCategory.energy) ...[
                  ActivityTrendChart(snapshot: snapshot),
                  const SizedBox(height: 14),
                  if (snapshot.foodDaysCount > 0 ||
                      snapshot.burnedDaysCount > 0 ||
                      _category == _AnalyticsCategory.energy) ...[
                    EnergyEstimateChart(snapshot: snapshot),
                    const SizedBox(height: 14),
                  ],
                ],

                // Mood chart & distribution
                if (_category == _AnalyticsCategory.all ||
                    _category == _AnalyticsCategory.mood) ...[
                  MoodAnalyticsCard(snapshot: snapshot),
                  const SizedBox(height: 14),
                ],

                // Hydration, Weight & Habits
                if (_category == _AnalyticsCategory.all ||
                    _category == _AnalyticsCategory.habits) ...[
                  HydrationTrendChart(
                    snapshot: snapshot,
                    unit: prefs.hydrationUnit,
                  ),
                  if (snapshot.weightDaysCount > 0) ...[
                    const SizedBox(height: 14),
                    WeightLogChart(
                      snapshot: snapshot,
                      unit: prefs.weightUnit,
                    ),
                  ],
                  if (snapshot.habitStats.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _HabitConsistencyCard(snapshot: snapshot),
                  ],
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

class _AnalyticsSummaryStrip extends StatelessWidget {
  const _AnalyticsSummaryStrip({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _SummaryTile(
                icon: Icons.bedtime_rounded,
                value: snapshot.avgSleepMinutes != null
                    ? UnitConverter.formatSleepDuration(
                        snapshot.avgSleepMinutes!,
                      )
                    : '—',
                label: 'Avg sleep',
                caption: snapshot.sleepDaysCount > 0
                    ? '${snapshot.sleepDaysCount}d logged'
                    : 'No data',
                surfaceColor: scheme.primaryContainer.withValues(alpha: 0.72),
                foregroundColor: scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SummaryTile(
                icon: Icons.directions_walk_rounded,
                value: snapshot.totalActivityMinutes > 0
                    ? UnitConverter.formatActivityDuration(
                        snapshot.totalActivityMinutes,
                      )
                    : '—',
                label: 'Active time',
                caption: snapshot.activeDaysCount > 0
                    ? '${snapshot.activeDaysCount} active d'
                    : 'No data',
                surfaceColor: scheme.secondaryContainer.withValues(alpha: 0.75),
                foregroundColor: scheme.onSecondaryContainer,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _SummaryTile(
                icon: Icons.mood_rounded,
                value: snapshot.avgMoodScore != null
                    ? '${snapshot.avgMoodScore!.toStringAsFixed(1)}/5'
                    : '—',
                label: 'Avg mood',
                caption: snapshot.moodDaysCount > 0
                    ? '${snapshot.moodDaysCount}d logged'
                    : 'No data',
                surfaceColor: scheme.tertiaryContainer.withValues(alpha: 0.75),
                foregroundColor: scheme.onTertiaryContainer,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SummaryTile(
                icon: Icons.restaurant_rounded,
                value: snapshot.avgFoodCalories != null
                    ? '~${snapshot.avgFoodCalories} kcal'
                    : '${snapshot.loggedDaysCount}/${snapshot.totalCalendarDays}',
                label: snapshot.avgFoodCalories != null
                    ? 'Avg intake'
                    : 'Days logged',
                caption: snapshot.avgFoodCalories != null
                    ? '${snapshot.foodDaysCount}d approx.'
                    : 'In period',
                surfaceColor: scheme.surfaceContainerHigh,
                foregroundColor: scheme.onSurface,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.caption,
    required this.surfaceColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final String value;
  final String label;
  final String caption;
  final Color surfaceColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: foregroundColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: foregroundColor.withValues(alpha: 0.85),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTypography.tabular(
              theme.textTheme.headlineSmall?.copyWith(
                color: foregroundColor,
                fontWeight: FontWeight.w700,
              ),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            caption,
            style: theme.textTheme.bodySmall?.copyWith(
              color: foregroundColor.withValues(alpha: 0.78),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _HabitConsistencyCard extends StatelessWidget {
  const _HabitConsistencyCard({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ExpressiveSurface(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.task_alt_rounded,
                  size: 19,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Habit consistency',
                        style: theme.textTheme.titleMedium),
                    Text(
                      'Completed across ${snapshot.loggedDaysCount} logged ${snapshot.loggedDaysCount == 1 ? 'day' : 'days'}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (final stat in snapshot.habitStats) ...[
            Row(
              children: [
                Icon(stat.habit.icon, size: 18, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    stat.habit.name,
                    style: theme.textTheme.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '${stat.completedCount}/${stat.recordedDaysInRange}',
                  style: AppTypography.tabular(
                    theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ExpressiveWavyProgress(
              value: stat.rateOfRecordedDays.clamp(0.0, 1.0),
              height: 10,
            ),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}
