import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/section_colors.dart';
import '../../../../core/utils/unit_converter.dart';
import '../../../../shared/models/mood_level.dart';
import '../../../../shared/models/user_preferences.dart';
import '../../../../shared/widgets/estimate_disclaimer_banner.dart';
import '../../../../shared/widgets/expressive_section.dart';
import '../../../../shared/widgets/metric_pill.dart';
import '../../domain/analytics_calculator.dart';

/// Shared helper to compute clean X-axis tick intervals so labels never collide.
double _xAxisInterval(int bucketCount) {
  if (bucketCount <= 7) return 1;
  if (bucketCount <= 12) return 2;
  if (bucketCount <= 31) return 5;
  return 15;
}

/// Interactive line chart for sleep duration with true missing-data gaps.
class SleepTrendChart extends StatelessWidget {
  const SleepTrendChart({
    super.key,
    required this.snapshot,
    this.targetSleepMinutes,
  });

  final AnalyticsSnapshot snapshot;
  final int? targetSleepMinutes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final sleepTone = SectionColors.sleep(theme.brightness);

    if (snapshot.sleepDaysCount == 0) {
      return _NoMetricDataCard(
        icon: Icons.bedtime_outlined,
        title: l10n.t('journal_sleep_duration'),
        message: 'No sleep entries recorded in this period.',
      );
    }

    final spots = <FlSpot>[];
    final targetHours =
        targetSleepMinutes != null ? targetSleepMinutes! / 60.0 : null;
    var maxHours = math.max(8.0, targetHours ?? 8.0);
    for (final b in snapshot.buckets) {
      if (b.avgSleepMinutes == null) {
        spots.add(FlSpot.nullSpot);
      } else {
        final hours = b.avgSleepMinutes! / 60.0;
        if (hours > maxHours) maxHours = hours;
        spots.add(FlSpot(b.index.toDouble(), hours));
      }
    }
    final maxY = (maxHours.ceil() + 1).clamp(8, 24).toDouble();

    return ExpressiveSurface(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ChartHeader(
            icon: Icons.bedtime_rounded,
            title: context.l10n.t('journal_sleep_duration'),
            subtitle:
                'Based on ${snapshot.sleepDaysCount} recorded ${snapshot.sleepDaysCount == 1 ? 'day' : 'days'} · Unrecorded days left blank',
            tone: sleepTone,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              MetricPill(
                icon: Icons.analytics_outlined,
                label:
                    'Avg ${UnitConverter.formatSleepDuration(snapshot.avgSleepMinutes!)}',
                backgroundColor: sleepTone.container,
                foregroundColor: sleepTone.onContainer,
              ),
              if (snapshot.minSleepMinutes != null &&
                  snapshot.maxSleepMinutes != null &&
                  snapshot.sleepDaysCount > 1)
                MetricPill(
                  icon: Icons.unfold_more_rounded,
                  label:
                      '${UnitConverter.formatSleepDuration(snapshot.minSleepMinutes!)} – ${UnitConverter.formatSleepDuration(snapshot.maxSleepMinutes!)}',
                ),
              if (snapshot.avgSleepQuality != null)
                MetricPill(
                  icon: Icons.auto_awesome_outlined,
                  label:
                      'Quality ${snapshot.avgSleepQuality!.toStringAsFixed(1)}/5',
                ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: math.max(1, snapshot.buckets.length - 1).toDouble(),
                minY: 0,
                maxY: maxY,
                extraLinesData: targetHours != null
                    ? ExtraLinesData(
                        horizontalLines: [
                          HorizontalLine(
                            y: targetHours,
                            color: sleepTone.accent.withValues(alpha: 0.65),
                            strokeWidth: 1.5,
                            dashArray: const [6, 4],
                            label: HorizontalLineLabel(
                              show: true,
                              alignment: Alignment.topRight,
                              padding: const EdgeInsets.only(
                                right: 4,
                                bottom: 2,
                              ),
                              style: AppTypography.tabular(
                                theme.textTheme.labelSmall?.copyWith(
                                  color: sleepTone.accent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              labelResolver: (_) => l10n.tf(
                                'targets_chart_line',
                                {
                                  'value': UnitConverter.formatSleepDuration(
                                    targetSleepMinutes!,
                                  ),
                                },
                              ),
                            ),
                          ),
                        ],
                      )
                    : const ExtraLinesData(),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY > 12 ? 4 : 2,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: scheme.outlineVariant.withValues(alpha: 0.35),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 34,
                      interval: maxY > 12 ? 4 : 2,
                      getTitlesWidget: (value, meta) {
                        if (value == 0 || value == maxY) {
                          return const SizedBox.shrink();
                        }
                        return Text(
                          '${value.toInt()}h',
                          style: AppTypography.tabular(
                            theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      interval: _xAxisInterval(snapshot.buckets.length),
                      getTitlesWidget: (value, meta) {
                        final idx = value.round();
                        if (idx < 0 || idx >= snapshot.buckets.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            snapshot.buckets[idx].label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => scheme.inverseSurface,
                    tooltipRoundedRadius: 12,
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final idx = spot.x.round();
                        final bucket = snapshot.buckets[idx];
                        final mins = (spot.y * 60).round();
                        final qualityLine = bucket.avgSleepQuality != null
                            ? '\nQuality: ${bucket.avgSleepQuality!.toStringAsFixed(1)}/5'
                            : '';
                        return LineTooltipItem(
                          '${bucket.tooltipLabel}\n${UnitConverter.formatSleepDuration(mins)}$qualityLine',
                          theme.textTheme.labelMedium!.copyWith(
                            color: scheme.onInverseSurface,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    preventCurveOverShooting: true,
                    color: sleepTone.accent,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, _, __, ___) => FlDotCirclePainter(
                        radius: snapshot.buckets.length > 40 ? 2.5 : 4,
                        color: sleepTone.accent,
                        strokeWidth: 2,
                        strokeColor: scheme.surfaceContainerLow,
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: sleepTone.accent.withValues(alpha: 0.12),
                    ),
                  ),
                ],
              ),
              duration: const Duration(milliseconds: 280),
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive bar chart for physical activity minutes on recorded active days.
class ActivityTrendChart extends StatelessWidget {
  const ActivityTrendChart({
    super.key,
    required this.snapshot,
    this.targetActivityMinutes,
  });

  final AnalyticsSnapshot snapshot;
  final int? targetActivityMinutes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final actTone = SectionColors.activity(theme.brightness);

    if (snapshot.activeDaysCount == 0) {
      return _NoMetricDataCard(
        icon: Icons.directions_walk_rounded,
        title: l10n.t('analytics_activity_trend'),
        message: 'No physical activity recorded in this period.',
      );
    }

    var maxMins = math.max(60, targetActivityMinutes ?? 60);
    for (final b in snapshot.buckets) {
      final m = b.totalActivityMinutes ?? 0;
      if (m > maxMins) maxMins = m;
    }
    final maxY = ((maxMins / 30).ceil() * 30).clamp(60, 10000).toDouble();
    final barWidth = snapshot.buckets.length <= 12
        ? 14.0
        : snapshot.buckets.length <= 31
            ? 6.0
            : 3.0;

    return ExpressiveSurface(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ChartHeader(
            icon: Icons.directions_walk_rounded,
            title: context.l10n.t('analytics_activity_trend'),
            subtitle:
                '${snapshot.activeDaysCount} active ${snapshot.activeDaysCount == 1 ? 'day' : 'days'} logged',
            tone: SectionColors.activity(theme.brightness),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              MetricPill(
                icon: Icons.timer_outlined,
                label:
                    'Total ${UnitConverter.formatActivityDuration(snapshot.totalActivityMinutes)}',
                backgroundColor:
                    SectionColors.activity(theme.brightness).container,
                foregroundColor:
                    SectionColors.activity(theme.brightness).onContainer,
              ),
              if (snapshot.avgActiveDayMinutes != null)
                MetricPill(
                  icon: Icons.show_chart_rounded,
                  label:
                      'Avg ${UnitConverter.formatActivityDuration(snapshot.avgActiveDayMinutes!)} / active day',
                ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 190,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                minY: 0,
                extraLinesData: targetActivityMinutes != null
                    ? ExtraLinesData(
                        horizontalLines: [
                          HorizontalLine(
                            y: targetActivityMinutes!.toDouble(),
                            color: actTone.accent.withValues(alpha: 0.65),
                            strokeWidth: 1.5,
                            dashArray: const [6, 4],
                            label: HorizontalLineLabel(
                              show: true,
                              alignment: Alignment.topRight,
                              padding: const EdgeInsets.only(
                                right: 4,
                                bottom: 2,
                              ),
                              style: AppTypography.tabular(
                                theme.textTheme.labelSmall?.copyWith(
                                  color: actTone.accent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              labelResolver: (_) => l10n.tf(
                                'targets_chart_line',
                                {
                                  'value': UnitConverter.formatActivityDuration(
                                    targetActivityMinutes!,
                                  ),
                                },
                              ),
                            ),
                          ),
                        ],
                      )
                    : const ExtraLinesData(),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 3,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: scheme.outlineVariant.withValues(alpha: 0.35),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      interval: maxY / 3,
                      getTitlesWidget: (value, _) {
                        if (value == 0) return const SizedBox.shrink();
                        return Text(
                          '${value.round()}m',
                          style: AppTypography.tabular(
                            theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, _) {
                        final idx = value.round();
                        final step =
                            _xAxisInterval(snapshot.buckets.length).toInt();
                        if (idx < 0 ||
                            idx >= snapshot.buckets.length ||
                            idx % step != 0) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            snapshot.buckets[idx].label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => scheme.inverseSurface,
                    tooltipRoundedRadius: 12,
                    getTooltipItem: (group, _, rod, __) {
                      final bucket = snapshot.buckets[group.x];
                      if (bucket.totalActivityMinutes == null) return null;
                      return BarTooltipItem(
                        '${bucket.tooltipLabel}\n${UnitConverter.formatActivityDuration(bucket.totalActivityMinutes!)}',
                        theme.textTheme.labelMedium!.copyWith(
                          color: scheme.onInverseSurface,
                        ),
                      );
                    },
                  ),
                ),
                barGroups: [
                  for (final b in snapshot.buckets)
                    BarChartGroupData(
                      x: b.index,
                      barRods: b.totalActivityMinutes != null
                          ? [
                              BarChartRodData(
                                toY: b.totalActivityMinutes!.toDouble(),
                                width: barWidth,
                                color: SectionColors.activity(theme.brightness)
                                    .accent,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(6),
                                ),
                              ),
                            ]
                          : const [],
                    ),
                ],
              ),
              duration: const Duration(milliseconds: 280),
            ),
          ),
          if (snapshot.activityBreakdown.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in snapshot.activityBreakdown.take(5))
                  MetricPill(
                    icon: item.type.icon,
                    label:
                        '${item.type.label} · ${UnitConverter.formatActivityDuration(item.totalMinutes)}',
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Interactive mood trend line (with missing-data breaks) + frequency breakdown.
class MoodAnalyticsCard extends StatelessWidget {
  const MoodAnalyticsCard({super.key, required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (snapshot.moodDaysCount == 0) {
      return _NoMetricDataCard(
        icon: Icons.mood_rounded,
        title: context.l10n.t('analytics_cat_mood'),
        message: 'No mood ratings recorded in this period.',
      );
    }

    final spots = <FlSpot>[
      for (final b in snapshot.buckets)
        b.avgMoodScore == null
            ? FlSpot.nullSpot
            : FlSpot(b.index.toDouble(), b.avgMoodScore!),
    ];

    return ExpressiveSurface(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ChartHeader(
            icon: Icons.mood_rounded,
            title: context.l10n.t('analytics_mood_overview'),
            subtitle:
                'Based on ${snapshot.moodDaysCount} recorded ${snapshot.moodDaysCount == 1 ? 'day' : 'days'}',
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: math.max(1, snapshot.buckets.length - 1).toDouble(),
                minY: 0.7,
                maxY: 5.3,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 1,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: scheme.outlineVariant.withValues(alpha: 0.35),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      interval: 1,
                      getTitlesWidget: (v, _) {
                        final score = v.round();
                        if (score < 1 ||
                            score > 5 ||
                            (v - score).abs() > 0.01) {
                          return const SizedBox.shrink();
                        }
                        return Text(
                          '$score',
                          style: AppTypography.tabular(
                            theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      interval: _xAxisInterval(snapshot.buckets.length),
                      getTitlesWidget: (value, _) {
                        final idx = value.round();
                        if (idx < 0 || idx >= snapshot.buckets.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            snapshot.buckets[idx].label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => scheme.inverseSurface,
                    tooltipRoundedRadius: 12,
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final bucket = snapshot.buckets[spot.x.round()];
                        final nearestMood = MoodLevel.fromScore(spot.y.round());
                        return LineTooltipItem(
                          '${bucket.tooltipLabel}\n${nearestMood?.label ?? spot.y.toStringAsFixed(1)} (${spot.y.toStringAsFixed(1)}/5)',
                          theme.textTheme.labelMedium!.copyWith(
                            color: scheme.onInverseSurface,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    preventCurveOverShooting: true,
                    color: scheme.tertiary,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                        radius: snapshot.buckets.length > 40 ? 2.5 : 4,
                        color: scheme.tertiary,
                        strokeWidth: 2,
                        strokeColor: scheme.surfaceContainerLow,
                      ),
                    ),
                  ),
                ],
              ),
              duration: const Duration(milliseconds: 280),
            ),
          ),
          const SizedBox(height: 18),
          for (final level in MoodLevel.values.reversed) ...[
            Builder(
              builder: (context) {
                final count = snapshot.moodDistribution[level] ?? 0;
                final ratio = snapshot.moodDaysCount == 0
                    ? 0.0
                    : count / snapshot.moodDaysCount;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Icon(
                        level.icon,
                        size: 18,
                        color: level.accentColor(scheme),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 68,
                        child: Text(
                          level.label,
                          style: theme.textTheme.labelMedium,
                        ),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 8,
                            backgroundColor: scheme.surfaceContainerHigh,
                            valueColor: AlwaysStoppedAnimation(
                              level.accentColor(scheme),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 28,
                        child: Text(
                          '$count',
                          textAlign: TextAlign.end,
                          style: AppTypography.tabular(
                            theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// Interactive hydration trend line respecting user unit preference.
class HydrationTrendChart extends StatelessWidget {
  const HydrationTrendChart({
    super.key,
    required this.snapshot,
    required this.unit,
    this.targetHydrationMl,
  });

  final AnalyticsSnapshot snapshot;
  final HydrationUnit unit;
  final int? targetHydrationMl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final hydroTone = SectionColors.hydration(theme.brightness);

    if (snapshot.hydrationDaysCount == 0) {
      return _NoMetricDataCard(
        icon: Icons.water_drop_outlined,
        title: l10n.t('unit_hydration'),
        message: 'No hydration entries recorded in this period.',
      );
    }

    final spots = <FlSpot>[];
    final targetDisplay = targetHydrationMl != null
        ? UnitConverter.hydrationFromMl(targetHydrationMl!, unit)
        : null;
    var maxDisplay = math.max(
      unit == HydrationUnit.ml ? 2000.0 : 64.0,
      targetDisplay ?? 0.0,
    );
    for (final b in snapshot.buckets) {
      if (b.avgHydrationMl == null) {
        spots.add(FlSpot.nullSpot);
      } else {
        final display =
            UnitConverter.hydrationFromMl(b.avgHydrationMl!.round(), unit);
        if (display > maxDisplay) maxDisplay = display;
        spots.add(FlSpot(b.index.toDouble(), display));
      }
    }
    final step = unit == HydrationUnit.ml ? 500.0 : 20.0;
    final maxY = ((maxDisplay / step).ceil() * step) + step;

    return ExpressiveSurface(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ChartHeader(
            icon: Icons.water_drop_rounded,
            title: context.l10n.t('unit_hydration'),
            subtitle:
                'Avg ${UnitConverter.formatHydration(snapshot.avgHydrationMl!, unit)} across ${snapshot.hydrationDaysCount} recorded ${snapshot.hydrationDaysCount == 1 ? 'day' : 'days'}',
            tone: SectionColors.hydration(theme.brightness),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 175,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: math.max(1, snapshot.buckets.length - 1).toDouble(),
                minY: 0,
                maxY: maxY,
                extraLinesData: targetDisplay != null
                    ? ExtraLinesData(
                        horizontalLines: [
                          HorizontalLine(
                            y: targetDisplay,
                            color: hydroTone.accent.withValues(alpha: 0.65),
                            strokeWidth: 1.5,
                            dashArray: const [6, 4],
                            label: HorizontalLineLabel(
                              show: true,
                              alignment: Alignment.topRight,
                              padding: const EdgeInsets.only(
                                right: 4,
                                bottom: 2,
                              ),
                              style: AppTypography.tabular(
                                theme.textTheme.labelSmall?.copyWith(
                                  color: hydroTone.accent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              labelResolver: (_) => l10n.tf(
                                'targets_chart_line',
                                {
                                  'value': UnitConverter.formatHydration(
                                    targetHydrationMl!,
                                    unit,
                                  ),
                                },
                              ),
                            ),
                          ),
                        ],
                      )
                    : const ExtraLinesData(),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 3,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: scheme.outlineVariant.withValues(alpha: 0.35),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 44,
                      interval: maxY / 3,
                      getTitlesWidget: (value, _) {
                        if (value == 0) return const SizedBox.shrink();
                        final label = unit == HydrationUnit.ml
                            ? '${(value / 1000).toStringAsFixed(1)}L'
                            : '${value.round()}oz';
                        return Text(
                          label,
                          style: AppTypography.tabular(
                            theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      interval: _xAxisInterval(snapshot.buckets.length),
                      getTitlesWidget: (value, _) {
                        final idx = value.round();
                        if (idx < 0 || idx >= snapshot.buckets.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            snapshot.buckets[idx].label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => scheme.inverseSurface,
                    tooltipRoundedRadius: 12,
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final bucket = snapshot.buckets[spot.x.round()];
                        final ml = UnitConverter.hydrationToMl(spot.y, unit);
                        return LineTooltipItem(
                          '${bucket.tooltipLabel}\n${UnitConverter.formatHydration(ml, unit)}',
                          theme.textTheme.labelMedium!.copyWith(
                            color: scheme.onInverseSurface,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    preventCurveOverShooting: true,
                    color: SectionColors.hydration(theme.brightness).accent,
                    barWidth: 2.8,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                        radius: snapshot.buckets.length > 40 ? 2.5 : 3.5,
                        color: SectionColors.hydration(theme.brightness).accent,
                        strokeWidth: 1.5,
                        strokeColor: scheme.surfaceContainerLow,
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: SectionColors.hydration(theme.brightness)
                          .accent
                          .withValues(alpha: 0.12),
                    ),
                  ),
                ],
              ),
              duration: const Duration(milliseconds: 280),
            ),
          ),
        ],
      ),
    );
  }
}

/// Neutral weight measurement log chart (only displayed when weight logs exist).
class WeightLogChart extends StatelessWidget {
  const WeightLogChart({
    super.key,
    required this.snapshot,
    required this.unit,
    this.targetWeightKg,
  });

  final AnalyticsSnapshot snapshot;
  final WeightUnit unit;
  final double? targetWeightKg;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bodyTone = SectionColors.body(theme.brightness);

    if (snapshot.weightDaysCount == 0) {
      return const SizedBox.shrink();
    }

    final spots = <FlSpot>[];
    double? minVal;
    double? maxVal;
    for (final b in snapshot.buckets) {
      if (b.avgWeightKg == null) {
        spots.add(FlSpot.nullSpot);
      } else {
        final display = UnitConverter.weightFromKg(b.avgWeightKg!, unit);
        minVal = minVal == null ? display : math.min(minVal, display);
        maxVal = maxVal == null ? display : math.max(maxVal, display);
        spots.add(FlSpot(b.index.toDouble(), display));
      }
    }

    final targetDisplay = targetWeightKg != null
        ? UnitConverter.weightFromKg(targetWeightKg!, unit)
        : null;
    if (targetDisplay != null) {
      minVal = math.min(minVal!, targetDisplay);
      maxVal = math.max(maxVal!, targetDisplay);
    }

    final padding = math.max(2.0, ((maxVal! - minVal!) * 0.25));
    final minY = math.max(0.0, (minVal - padding).floorToDouble());
    final maxY = (maxVal + padding).ceilToDouble();

    return ExpressiveSurface(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ChartHeader(
            icon: Icons.monitor_weight_outlined,
            title: context.l10n.t('analytics_weight_log'),
            subtitle:
                'Latest ${UnitConverter.formatWeight(snapshot.latestWeightKg!, unit)} · ${snapshot.weightDaysCount} recorded ${snapshot.weightDaysCount == 1 ? 'entry' : 'entries'}',
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 165,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: math.max(1, snapshot.buckets.length - 1).toDouble(),
                minY: minY,
                maxY: maxY,
                extraLinesData: targetDisplay != null
                    ? ExtraLinesData(
                        horizontalLines: [
                          HorizontalLine(
                            y: targetDisplay,
                            color: bodyTone.accent.withValues(alpha: 0.85),
                            strokeWidth: 1.8,
                            dashArray: const [6, 4],
                            label: HorizontalLineLabel(
                              show: true,
                              alignment: Alignment.topRight,
                              padding: const EdgeInsets.only(
                                right: 4,
                                bottom: 2,
                              ),
                              style: AppTypography.tabular(
                                theme.textTheme.labelSmall?.copyWith(
                                  color: bodyTone.accent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              labelResolver: (_) => l10n.tf(
                                'targets_chart_line',
                                {
                                  'value': UnitConverter.formatWeight(
                                    targetWeightKg!,
                                    unit,
                                  ),
                                },
                              ),
                            ),
                          ),
                        ],
                      )
                    : const ExtraLinesData(),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: scheme.outlineVariant.withValues(alpha: 0.35),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 42,
                      getTitlesWidget: (v, _) => Text(
                        v.toStringAsFixed(0),
                        style: AppTypography.tabular(
                          theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      interval: _xAxisInterval(snapshot.buckets.length),
                      getTitlesWidget: (value, _) {
                        final idx = value.round();
                        if (idx < 0 || idx >= snapshot.buckets.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            snapshot.buckets[idx].label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => scheme.inverseSurface,
                    tooltipRoundedRadius: 12,
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final bucket = snapshot.buckets[spot.x.round()];
                        return LineTooltipItem(
                          '${bucket.tooltipLabel}\n${spot.y.toStringAsFixed(1)} ${unit.symbol}',
                          theme.textTheme.labelMedium!.copyWith(
                            color: scheme.onInverseSurface,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: false,
                    color: scheme.secondary,
                    barWidth: 2.5,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                        radius: 4,
                        color: scheme.secondary,
                        strokeWidth: 2,
                        strokeColor: scheme.surfaceContainerLow,
                      ),
                    ),
                  ),
                ],
              ),
              duration: const Duration(milliseconds: 280),
            ),
          ),
        ],
      ),
    );
  }
}

/// Neutral grouped bar chart comparing rough estimated food intake vs.
/// estimated physical activity burn across the selected period.
class EnergyEstimateChart extends StatelessWidget {
  const EnergyEstimateChart({super.key, required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (snapshot.foodDaysCount == 0 && snapshot.burnedDaysCount == 0) {
      return _NoMetricDataCard(
        icon: Icons.restaurant_outlined,
        title: context.l10n.t('analytics_energy_estimates'),
        message: 'No food or activity entries recorded in this period.',
      );
    }

    var maxKcal = 500.0;
    for (final b in snapshot.buckets) {
      if ((b.avgFoodCalories ?? 0) > maxKcal) {
        maxKcal = b.avgFoodCalories!;
      }
      if ((b.avgBurnedCalories ?? 0) > maxKcal) {
        maxKcal = b.avgBurnedCalories!;
      }
    }
    final maxY = ((maxKcal / 250).ceil() * 250 + 250).toDouble();
    final isDense = snapshot.buckets.length > 14;
    final rodWidth = isDense ? 3.5 : 8.0;

    return ExpressiveSurface(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ChartHeader(
            icon: Icons.balance_rounded,
            title: context.l10n.t('analytics_energy_estimates'),
            subtitle: snapshot.range == AnalyticsRange.year
                ? 'Monthly daily averages · Unrecorded months left blank'
                : 'Intake vs. activity burn · Unrecorded days left blank',
            tone: SectionColors.energy(theme.brightness),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (snapshot.avgFoodCalories != null)
                MetricPill(
                  icon: Icons.restaurant_rounded,
                  label:
                      'Avg intake ~${snapshot.avgFoodCalories} kcal (${snapshot.foodDaysCount}d)',
                  backgroundColor:
                      SectionColors.food(theme.brightness).container,
                  foregroundColor:
                      SectionColors.food(theme.brightness).onContainer,
                ),
              if (snapshot.avgBurnedCalories != null)
                MetricPill(
                  icon: Icons.local_fire_department_outlined,
                  label:
                      'Avg burn ~${snapshot.avgBurnedCalories} kcal (${snapshot.burnedDaysCount}d)',
                  backgroundColor:
                      SectionColors.activity(theme.brightness).container,
                  foregroundColor:
                      SectionColors.activity(theme.brightness).onContainer,
                ),
              if (snapshot.foodDaysCount > 0 || snapshot.burnedDaysCount > 0)
                MetricPill(
                  icon: Icons.swap_vert_rounded,
                  label:
                      'Total net ${(snapshot.totalFoodCalories - snapshot.totalBurnedCalories) > 0 ? '+' : ''}${snapshot.totalFoodCalories - snapshot.totalBurnedCalories} kcal',
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _LegendDot(
                color: SectionColors.food(theme.brightness).accent,
                label: 'Intake (est.)',
              ),
              const SizedBox(width: 14),
              _LegendDot(
                color: SectionColors.activity(theme.brightness).accent,
                label: 'Activity burn (est.)',
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                minY: 0,
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 4,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: scheme.outlineVariant.withValues(alpha: 0.35),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 42,
                      interval: maxY / 4,
                      getTitlesWidget: (value, _) {
                        if (value == 0 || value >= maxY) {
                          return const SizedBox.shrink();
                        }
                        return Text(
                          '${value.round()}',
                          style: AppTypography.tabular(
                            theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      getTitlesWidget: (value, _) {
                        final idx = value.round();
                        if (idx < 0 || idx >= snapshot.buckets.length) {
                          return const SizedBox.shrink();
                        }
                        final step =
                            _xAxisInterval(snapshot.buckets.length).round();
                        if (idx % step != 0 &&
                            idx != snapshot.buckets.length - 1) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            snapshot.buckets[idx].label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => scheme.inverseSurface,
                    tooltipRoundedRadius: 12,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final bucket = snapshot.buckets[group.x];
                      if (bucket.avgFoodCalories == null &&
                          bucket.avgBurnedCalories == null) {
                        return null;
                      }
                      final lines = <String>[bucket.tooltipLabel];
                      if (bucket.avgFoodCalories != null) {
                        lines.add(
                          'Intake: ~${bucket.avgFoodCalories!.round()} kcal',
                        );
                      }
                      if (bucket.avgBurnedCalories != null) {
                        lines.add(
                          'Burn: ~${bucket.avgBurnedCalories!.round()} kcal',
                        );
                      }
                      return BarTooltipItem(
                        lines.join('\n'),
                        theme.textTheme.labelMedium!.copyWith(
                          color: scheme.onInverseSurface,
                        ),
                      );
                    },
                  ),
                ),
                barGroups: [
                  for (final b in snapshot.buckets)
                    BarChartGroupData(
                      x: b.index,
                      barsSpace: isDense ? 1.5 : 3,
                      barRods: [
                        BarChartRodData(
                          toY: b.avgFoodCalories ?? 0,
                          width: rodWidth,
                          color: b.avgFoodCalories != null
                              ? SectionColors.food(theme.brightness).accent
                              : Colors.transparent,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                        BarChartRodData(
                          toY: b.avgBurnedCalories ?? 0,
                          width: rodWidth,
                          color: b.avgBurnedCalories != null
                              ? SectionColors.activity(theme.brightness).accent
                              : Colors.transparent,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              duration: const Duration(milliseconds: 280),
            ),
          ),
          const SizedBox(height: 14),
          const EstimateDisclaimerBanner(compact: true),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: theme.textTheme.labelSmall),
      ],
    );
  }
}

class _ChartHeader extends StatelessWidget {
  const _ChartHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.tone,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final CategoryTone? tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: tone?.container ?? scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            size: 19,
            color: tone?.onContainer ?? scheme.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(subtitle, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _NoMetricDataCard extends StatelessWidget {
  const _NoMetricDataCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ExpressiveSurface(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(color: scheme.onSurface)),
                const SizedBox(height: 2),
                Text(message, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
