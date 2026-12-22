import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/motion/daylog_motion.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/section_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/widgets/daylog_motion_widgets.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../journal/data/journal_repository.dart';
import '../../settings/data/preferences_repository.dart';
import '../data/step_counter_service.dart';

/// Dedicated offline hardware step counter page under More (`/more/steps`).
///
/// Displays live today steps, automatic daily sync into each day's journal
/// record, a prominent phone-only counting disclaimer, optional daily step
/// target, a 7-day bar chart, and recent daily step history.
class StepsScreen extends ConsumerStatefulWidget {
  const StepsScreen({super.key});

  @override
  ConsumerState<StepsScreen> createState() => _StepsScreenState();
}

class _StepsScreenState extends ConsumerState<StepsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(stepCounterProvider.notifier).refreshAndSync();
      }
    });
  }

  Future<void> _onToggleTracking(bool value) async {
    final l10n = context.l10n;
    final outcome =
        await ref.read(stepCounterProvider.notifier).setTrackingEnabled(value);
    if (!mounted) return;
    if (!value) {
      showDaylogFeedback(context, message: l10n.t('steps_tracking_paused_msg'));
      return;
    }
    switch (outcome) {
      case StepEnableOutcome.enabled:
        showDaylogFeedback(
          context,
          message: l10n.t('steps_tracking_enabled_msg'),
        );
      case StepEnableOutcome.permissionDenied:
        showDaylogFeedback(
          context,
          message: l10n.t('steps_permission_denied_msg'),
          isError: true,
        );
      case StepEnableOutcome.sensorUnavailable:
        showDaylogFeedback(
          context,
          message: l10n.t('steps_sensor_unavailable_msg'),
          isError: true,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final tone = SectionColors.activity(brightness);

    final prefs = ref.watch(userPreferencesProvider);
    final stepStatus = ref.watch(stepCounterProvider);
    final recordsAsync = ref.watch(allRecordsProvider);
    final latestHeight = ref.watch(latestHeightProvider).valueOrNull;

    final records = recordsAsync.valueOrNull ?? const <DailyRecord>[];
    final today = DaylogDateUtils.today();
    final todayKey = DaylogDateUtils.toDateKey(today);

    final recordsByDate = {for (final r in records) r.dateKey: r};
    final dbTodaySteps = recordsByDate[todayKey]?.steps ?? 0;
    final todaySteps = math.max(dbTodaySteps, stepStatus.todaySteps);
    final targetSteps = prefs.targetDailySteps;
    final progress =
        targetSteps > 0 ? (todaySteps / targetSteps).clamp(0.0, 1.0) : 0.0;
    final progressPercent =
        targetSteps > 0 ? ((todaySteps / targetSteps) * 100).round() : 0;

    final distanceLabel = UnitConverter.formatStepDistance(
      todaySteps,
      prefs.heightUnit,
      heightCm: latestHeight?.heightCm,
    );

    // Build last 7 calendar days for honest bar chart (unrecorded stays null).
    final last7Days = List<DateTime>.generate(
      7,
      (i) => today.subtract(Duration(days: 6 - i)),
    );
    final last7Steps = <int?>[
      for (final day in last7Days)
        () {
          final key = DaylogDateUtils.toDateKey(day);
          if (key == todayKey) {
            return todaySteps > 0 ? todaySteps : null;
          }
          final val = recordsByDate[key]?.steps;
          return (val != null && val > 0) ? val : null;
        }(),
    ];

    final recorded7Values = last7Steps.whereType<int>().toList();
    final avg7Steps = recorded7Values.isEmpty
        ? null
        : (recorded7Values.reduce((a, b) => a + b) / recorded7Values.length)
            .round();

    // Recent days with recorded steps (up to 30 days, newest first).
    final stepHistory = <({String dateKey, int steps})>[];
    final seenDates = <String>{};
    if (todaySteps > 0) {
      stepHistory.add((dateKey: todayKey, steps: todaySteps));
      seenDates.add(todayKey);
    }
    for (final r in records) {
      if (seenDates.contains(r.dateKey)) continue;
      if (r.steps != null && r.steps! > 0) {
        stepHistory.add((dateKey: r.dateKey, steps: r.steps!));
        seenDates.add(r.dateKey);
      }
      if (stepHistory.length >= 30) break;
    }

    final statusLabel = !stepStatus.sensorAvailable
        ? l10n.t('steps_status_no_sensor')
        : stepStatus.isActivelyTracking
            ? l10n.t('steps_status_active')
            : (stepStatus.enabled && !stepStatus.hasPermission)
                ? l10n.t('steps_status_permission')
                : l10n.t('steps_status_paused');

    final statusIcon = !stepStatus.sensorAvailable
        ? Icons.sensors_off_rounded
        : stepStatus.isActivelyTracking
            ? Icons.sensors_rounded
            : Icons.pause_circle_outline_rounded;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('steps_title')),
        actions: [
          IconButton(
            tooltip: l10n.t('steps_sync_now'),
            onPressed: stepStatus.isSyncing
                ? null
                : () async {
                    await ref
                        .read(stepCounterProvider.notifier)
                        .refreshAndSync();
                    if (context.mounted) {
                      showDaylogFeedback(
                        context,
                        message: l10n.t('steps_synced_msg'),
                      );
                    }
                  },
            icon: stepStatus.isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 36),
        children: [
          // 1. Prominent Phone-Only Warning Banner
          DaylogStaggeredReveal(
            index: 0,
            child: ExpressiveSurface(
              color: scheme.tertiaryContainer.withValues(alpha: 0.65),
              showBorder: true,
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: scheme.tertiary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.smartphone_rounded,
                      size: 20,
                      color: scheme.onTertiaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.t('steps_phone_only_title'),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: scheme.onTertiaryContainer,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          l10n.t('steps_phone_only_warning'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onTertiaryContainer
                                .withValues(alpha: 0.92),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 2. Hero Ring & Live Today Counter Card
          DaylogStaggeredReveal(
            index: 1,
            child: ExpressiveSurface(
              color: scheme.surfaceContainerLow,
              showBorder: true,
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l10n.t('steps_today_label'),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: stepStatus.isActivelyTracking
                              ? tone.container
                              : scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              statusIcon,
                              size: 14,
                              color: stepStatus.isActivelyTracking
                                  ? tone.onContainer
                                  : scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              statusLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: stepStatus.isActivelyTracking
                                    ? tone.onContainer
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _StepProgressRing(
                    progress: progress,
                    steps: todaySteps,
                    targetSteps: targetSteps,
                    accentColor: tone.accent,
                    trackColor: tone.container.withValues(alpha: 0.65),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      _MetricPill(
                        icon: Icons.straighten_rounded,
                        label: '~$distanceLabel',
                        backgroundColor: scheme.surfaceContainerHighest,
                        foregroundColor: scheme.onSurface,
                      ),
                      _MetricPill(
                        icon: Icons.flag_outlined,
                        label:
                            '$progressPercent% · ${UnitConverter.formatStepsCount(targetSteps)}',
                        backgroundColor: tone.container,
                        foregroundColor: tone.onContainer,
                      ),
                      if (avg7Steps != null)
                        _MetricPill(
                          icon: Icons.bar_chart_rounded,
                          label: l10n.tf('steps_7d_avg_chip', {
                            'avg': UnitConverter.formatStepsCount(avg7Steps),
                          }),
                          backgroundColor: scheme.surfaceContainerHighest,
                          foregroundColor: scheme.onSurfaceVariant,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.t('steps_auto_saved_note'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Automatic Tracking & Goal Settings
          SectionHeader(
            title: l10n.t('steps_controls_section'),
            padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          DaylogStaggeredReveal(
            index: 2,
            child: ExpressiveGroup(
              surfaceColor: scheme.surfaceContainerLow,
              children: [
                SwitchListTile(
                  secondary: ExpressiveIconBadge(
                    icon: Icons.directions_walk_rounded,
                    backgroundColor: tone.container,
                    foregroundColor: tone.onContainer,
                  ),
                  title: Text(l10n.t('steps_auto_toggle_title')),
                  subtitle: Text(
                    stepStatus.sensorAvailable
                        ? l10n.t('steps_auto_toggle_sub')
                        : l10n.t('steps_sensor_unavailable_msg'),
                  ),
                  value: stepStatus.enabled && stepStatus.hasPermission,
                  onChanged: stepStatus.sensorAvailable
                      ? (val) => _onToggleTracking(val)
                      : null,
                ),
                if (stepStatus.sensorAvailable && !stepStatus.hasPermission)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => _onToggleTracking(true),
                          icon: const Icon(Icons.verified_user_outlined,
                              size: 18),
                          label: Text(l10n.t('steps_grant_permission')),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => ref
                              .read(stepCounterProvider.notifier)
                              .openAppSettings(),
                          icon: const Icon(Icons.settings_outlined, size: 18),
                          label: Text(l10n.t('steps_open_settings')),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            l10n.t('steps_daily_goal_label'),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${UnitConverter.formatStepsCount(targetSteps)} ${l10n.t('steps_unit')}',
                            style: AppTypography.tabular(
                              theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: tone.accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Slider(
                        value: targetSteps.clamp(2000, 20000).toDouble(),
                        min: 2000,
                        max: 20000,
                        divisions: 36,
                        activeColor: tone.accent,
                        onChanged: (v) {
                          final rounded = ((v / 500).round() * 500);
                          ref
                              .read(userPreferencesProvider.notifier)
                              .setTargetDailySteps(rounded);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 4. Last 7 Days Bar Chart
          SectionHeader(
            title: l10n.t('steps_last_7_days'),
            padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
          ),
          DaylogStaggeredReveal(
            index: 3,
            child: DaylogChartReveal(
              child: ExpressiveSurface(
                color: scheme.surfaceContainerLow,
                showBorder: true,
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 175,
                      child: _SevenDayStepsChart(
                        days: last7Days,
                        values: last7Steps,
                        targetSteps: targetSteps,
                        accentColor: tone.accent,
                        mutedColor: scheme.surfaceContainerHighest,
                        labelColor: scheme.onSurfaceVariant,
                        locale: prefs.language.code,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.t('steps_chart_honest_note'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 5. Recorded Daily History
          SectionHeader(
            title: l10n.t('steps_history_section'),
            padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
          ),
          if (stepHistory.isEmpty)
            ExpressiveSurface(
              color: scheme.surfaceContainerLow,
              showBorder: true,
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  ExpressiveIconBadge(
                    icon: Icons.directions_walk_rounded,
                    backgroundColor: tone.container,
                    foregroundColor: tone.onContainer,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      l10n.t('steps_history_empty'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            ExpressiveGroup(
              surfaceColor: scheme.surfaceContainerLow,
              children: [
                for (final item in stepHistory)
                  ListTile(
                    leading: ExpressiveIconBadge(
                      icon: Icons.directions_walk_rounded,
                      backgroundColor: item.steps >= targetSteps
                          ? tone.container
                          : scheme.surfaceContainerHighest,
                      foregroundColor: item.steps >= targetSteps
                          ? tone.onContainer
                          : scheme.onSurfaceVariant,
                    ),
                    title: Text(
                      item.dateKey == todayKey
                          ? l10n.t('common_today')
                          : DaylogDateUtils.formatShortDate(
                              DaylogDateUtils.parseDateKey(item.dateKey),
                              locale: prefs.language.code,
                            ),
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '~${UnitConverter.formatStepDistance(item.steps, prefs.heightUnit, heightCm: latestHeight?.heightCm)}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          UnitConverter.formatStepsCount(item.steps),
                          style: AppTypography.tabular(
                            theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: item.steps >= targetSteps
                                  ? tone.accent
                                  : scheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                    onTap: () => context.push('/entry/${item.dateKey}'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _StepProgressRing extends StatelessWidget {
  const _StepProgressRing({
    required this.progress,
    required this.steps,
    required this.targetSteps,
    required this.accentColor,
    required this.trackColor,
  });

  final double progress;
  final int steps;
  final int targetSteps;
  final Color accentColor;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final duration = DaylogMotion.resolveDuration(context, DaylogMotion.rings);

    return SizedBox(
      width: 176,
      height: 176,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: progress),
        duration: duration,
        curve: DaylogMotion.emphasizedDecelerate,
        builder: (context, animatedProgress, _) {
          return CustomPaint(
            painter: _SingleRingPainter(
              progress: animatedProgress,
              accentColor: accentColor,
              trackColor: trackColor,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.directions_walk_rounded,
                    size: 24,
                    color: accentColor,
                  ),
                  const SizedBox(height: 4),
                  DaylogAnimatedMetricText(
                    text: UnitConverter.formatStepsCount(steps),
                    style: AppTypography.tabular(
                      theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ),
                  Text(
                    l10n.t('steps_unit'),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SingleRingPainter extends CustomPainter {
  const _SingleRingPainter({
    required this.progress,
    required this.accentColor,
    required this.trackColor,
  });

  final double progress;
  final Color accentColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 14.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0.001) {
      final sweep = (progress.clamp(0.0, 1.0)) * 2 * math.pi;
      final fgPaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        fgPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SingleRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.trackColor != trackColor;
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foregroundColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.tabular(
              Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: foregroundColor,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SevenDayStepsChart extends StatelessWidget {
  const _SevenDayStepsChart({
    required this.days,
    required this.values,
    required this.targetSteps,
    required this.accentColor,
    required this.mutedColor,
    required this.labelColor,
    required this.locale,
  });

  final List<DateTime> days;
  final List<int?> values;
  final int targetSteps;
  final Color accentColor;
  final Color mutedColor;
  final Color labelColor;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final maxVal = values.whereType<int>().fold<int>(
          targetSteps,
          (prev, el) => el > prev ? el : prev,
        );
    final maxY =
        ((maxVal / 1000).ceil() * 1000).toDouble().clamp(2000.0, 300000.0);

    return BarChart(
      BarChartData(
        maxY: maxY,
        minY: 0,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 4,
          getDrawingHorizontalLine: (value) => FlLine(
            color: labelColor.withValues(alpha: 0.12),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(
              y: targetSteps.toDouble(),
              color: accentColor.withValues(alpha: 0.55),
              strokeWidth: 1.4,
              dashArray: [6, 4],
            ),
          ],
        ),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 38,
              interval: maxY / 2,
              getTitlesWidget: (val, meta) {
                if (val == 0) return const SizedBox.shrink();
                final k = val / 1000;
                final label = k == k.roundToDouble()
                    ? '${k.toInt()}k'
                    : '${k.toStringAsFixed(1)}k';
                return Text(
                  label,
                  style: AppTypography.tabular(
                    TextStyle(
                      color: labelColor,
                      fontSize: 11,
                    ),
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              getTitlesWidget: (val, meta) {
                final idx = val.toInt();
                if (idx < 0 || idx >= days.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    DaylogDateUtils.formatWeekdayShort(
                      days[idx],
                      locale: locale,
                    ),
                    style: TextStyle(
                      color: idx == days.length - 1 ? accentColor : labelColor,
                      fontSize: 11,
                      fontWeight: idx == days.length - 1
                          ? FontWeight.w800
                          : FontWeight.w500,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final raw = values[group.x];
              if (raw == null) return null;
              return BarTooltipItem(
                UnitConverter.formatStepsCount(raw),
                TextStyle(
                  color: Theme.of(context).colorScheme.onInverseSurface,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              );
            },
          ),
        ),
        barGroups: [
          for (var i = 0; i < days.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: (values[i] ?? 0).toDouble(),
                  width: 18,
                  color: values[i] == null
                      ? mutedColor
                      : (values[i]! >= targetSteps
                          ? accentColor
                          : accentColor.withValues(alpha: 0.7)),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: maxY,
                    color: mutedColor.withValues(alpha: 0.35),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
