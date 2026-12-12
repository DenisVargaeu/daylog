import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../journal/data/journal_repository.dart';
import '../../settings/data/preferences_repository.dart';
import '../domain/analytics_calculator.dart';
import 'widgets/analytics_charts.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  AnalyticsRange _range = AnalyticsRange.month;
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
        loading: () => const Center(child: CircularProgressIndicator()),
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
                    IconButton(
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
                    IconButton(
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
                // Summary strip
                _AnalyticsSummaryStrip(snapshot: snapshot),
                const SizedBox(height: 14),

                // Sleep chart
                SleepTrendChart(snapshot: snapshot),
                const SizedBox(height: 14),

                // Activity chart
                ActivityTrendChart(snapshot: snapshot),
                const SizedBox(height: 14),

                // Approximate energy estimates (food intake vs. activity burn)
                if (snapshot.foodDaysCount > 0 ||
                    snapshot.burnedDaysCount > 0) ...[
                  EnergyEstimateChart(snapshot: snapshot),
                  const SizedBox(height: 14),
                ],

                // Mood chart & distribution
                MoodAnalyticsCard(snapshot: snapshot),
                const SizedBox(height: 14),

                // Hydration chart
                HydrationTrendChart(
                  snapshot: snapshot,
                  unit: prefs.hydrationUnit,
                ),

                // Weight log (neutral, only when weight entries exist)
                if (snapshot.weightDaysCount > 0) ...[
                  const SizedBox(height: 14),
                  WeightLogChart(
                    snapshot: snapshot,
                    unit: prefs.weightUnit,
                  ),
                ],

                // Habit consistency
                if (snapshot.habitStats.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _HabitConsistencyCard(snapshot: snapshot),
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ExpressiveSurface(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _SummaryColumn(
                value: snapshot.avgSleepMinutes != null
                    ? UnitConverter.formatSleepDuration(
                        snapshot.avgSleepMinutes!,
                      )
                    : '—',
                label: 'Avg sleep',
                caption: snapshot.sleepDaysCount > 0
                    ? '${snapshot.sleepDaysCount}d'
                    : 'No data',
              ),
            ),
            VerticalDivider(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
              width: 18,
            ),
            Expanded(
              child: _SummaryColumn(
                value: snapshot.totalActivityMinutes > 0
                    ? UnitConverter.formatActivityDuration(
                        snapshot.totalActivityMinutes,
                      )
                    : '—',
                label: 'Active time',
                caption: snapshot.activeDaysCount > 0
                    ? '${snapshot.activeDaysCount} active d'
                    : 'No data',
              ),
            ),
            VerticalDivider(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
              width: 18,
            ),
            Expanded(
              child: _SummaryColumn(
                value: snapshot.avgMoodScore != null
                    ? '${snapshot.avgMoodScore!.toStringAsFixed(1)}/5'
                    : '—',
                label: 'Avg mood',
                caption: snapshot.moodDaysCount > 0
                    ? '${snapshot.moodDaysCount}d'
                    : 'No data',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryColumn extends StatelessWidget {
  const _SummaryColumn({
    required this.value,
    required this.label,
    required this.caption,
  });

  final String value;
  final String label;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: AppTypography.tabular(theme.textTheme.titleLarge),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(label, style: theme.textTheme.labelMedium),
        Text(caption, style: theme.textTheme.bodySmall),
      ],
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
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: stat.rateOfRecordedDays.clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: scheme.surfaceContainerHigh,
                valueColor: AlwaysStoppedAnimation(scheme.primary),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
