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
import '../data/screen_time_service.dart';

/// Dedicated offline Screen Time page under More (`/more/screen-time`).
///
/// Reads Android's local `UsageStatsManager` (same system source as Digital
/// Wellbeing), syncs daily totals into SQLite automatically, shows top apps
/// today, night-time usage (`22:00`–`05:00`), screen wakeups, a 7-day honest
/// bar chart, and recent recorded history.
class ScreenTimeScreen extends ConsumerStatefulWidget {
  const ScreenTimeScreen({super.key});

  @override
  ConsumerState<ScreenTimeScreen> createState() => _ScreenTimeScreenState();
}

class _ScreenTimeScreenState extends ConsumerState<ScreenTimeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(screenTimeProvider.notifier).refreshAndSync();
      }
    });
  }

  Future<void> _onToggleTracking(bool value) async {
    final l10n = context.l10n;
    final hasPerm =
        await ref.read(screenTimeProvider.notifier).setTrackingEnabled(value);
    if (!mounted) return;

    if (!value) {
      showDaylogFeedback(context, message: l10n.t('st_tracking_paused_msg'));
      return;
    }

    if (hasPerm) {
      showDaylogFeedback(context, message: l10n.t('st_tracking_enabled_msg'));
    } else {
      showDaylogFeedback(
        context,
        message: l10n.t('st_permission_needed_msg'),
        icon: Icons.admin_panel_settings_outlined,
      );
      await ref.read(screenTimeProvider.notifier).openUsageAccessSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final tone = SectionColors.sleep(brightness);

    final prefs = ref.watch(userPreferencesProvider);
    final stStatus = ref.watch(screenTimeProvider);
    final recordsAsync = ref.watch(allRecordsProvider);

    final records = recordsAsync.valueOrNull ?? const <DailyRecord>[];
    final today = DaylogDateUtils.today();
    final todayKey = DaylogDateUtils.toDateKey(today);

    final recordsByDate = {for (final r in records) r.dateKey: r};
    final dbTodayMinutes = recordsByDate[todayKey]?.screenTimeMinutes ?? 0;
    final todayMinutes = math.max(dbTodayMinutes, stStatus.todayMinutes);
    final targetMinutes = prefs.targetScreenTimeMinutes;
    final progress = targetMinutes > 0
        ? (todayMinutes / targetMinutes).clamp(0.0, 1.0)
        : 0.0;

    // Build last 7 calendar days honestly (unrecorded stays null).
    final last7Days = List<DateTime>.generate(
      7,
      (i) => today.subtract(Duration(days: 6 - i)),
    );
    final last7Minutes = <int?>[
      for (final day in last7Days)
        () {
          final key = DaylogDateUtils.toDateKey(day);
          if (key == todayKey) {
            return todayMinutes > 0 ? todayMinutes : null;
          }
          final val = recordsByDate[key]?.screenTimeMinutes;
          return (val != null && val > 0) ? val : null;
        }(),
    ];

    final recorded7Values = last7Minutes.whereType<int>().toList();
    final avg7Minutes = recorded7Values.isEmpty
        ? null
        : (recorded7Values.reduce((a, b) => a + b) / recorded7Values.length)
            .round();

    // Recent days with recorded screen time (up to 30 days, newest first).
    final stHistory = <({String dateKey, int minutes})>[];
    final seenDates = <String>{};
    if (todayMinutes > 0) {
      stHistory.add((dateKey: todayKey, minutes: todayMinutes));
      seenDates.add(todayKey);
    }
    for (final r in records) {
      if (seenDates.contains(r.dateKey)) continue;
      if (r.screenTimeMinutes != null && r.screenTimeMinutes! > 0) {
        stHistory.add((dateKey: r.dateKey, minutes: r.screenTimeMinutes!));
        seenDates.add(r.dateKey);
      }
      if (stHistory.length >= 30) break;
    }

    final statusLabel = stStatus.isActivelyTracking
        ? l10n.t('st_status_active')
        : (!stStatus.hasPermission && stStatus.enabled)
            ? l10n.t('st_status_permission')
            : l10n.t('st_status_paused');

    final statusIcon = stStatus.isActivelyTracking
        ? Icons.phone_android_rounded
        : (!stStatus.hasPermission && stStatus.enabled)
            ? Icons.lock_clock_outlined
            : Icons.pause_circle_outline_rounded;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('st_title')),
        actions: [
          IconButton(
            tooltip: l10n.t('st_sync_now'),
            onPressed: stStatus.isSyncing
                ? null
                : () async {
                    await ref
                        .read(screenTimeProvider.notifier)
                        .refreshAndSync();
                    if (context.mounted) {
                      showDaylogFeedback(
                        context,
                        message: l10n.t('st_synced_msg'),
                      );
                    }
                  },
            icon: stStatus.isSyncing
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
          // 1. Honest Offline Usage Access Info Banner
          DaylogStaggeredReveal(
            index: 0,
            child: ExpressiveSurface(
              color: scheme.secondaryContainer.withValues(alpha: 0.55),
              showBorder: true,
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: scheme.secondary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.phonelink_lock_rounded,
                      size: 20,
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.t('st_info_title'),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: scheme.onSecondaryContainer,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          l10n.t('st_info_body'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSecondaryContainer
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

          // 2. Hero Ring & Live Today Summary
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
                        l10n.t('st_today_label'),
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
                          color: stStatus.isActivelyTracking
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
                              color: stStatus.isActivelyTracking
                                  ? tone.onContainer
                                  : scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              statusLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: stStatus.isActivelyTracking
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
                  _ScreenTimeRing(
                    progress: progress,
                    minutes: todayMinutes,
                    accentColor: tone.accent,
                    trackColor: tone.container.withValues(alpha: 0.65),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      if (stStatus.screenWakeups > 0)
                        _StMetricPill(
                          icon: Icons.touch_app_outlined,
                          label: l10n.tf('st_wakeups_chip', {
                            'count': stStatus.screenWakeups,
                          }),
                          backgroundColor: scheme.surfaceContainerHighest,
                          foregroundColor: scheme.onSurface,
                        ),
                      if (stStatus.lateNightMinutes > 0)
                        _StMetricPill(
                          icon: Icons.nights_stay_outlined,
                          label: l10n.tf('st_night_chip', {
                            'dur': UnitConverter.formatSleepDuration(
                              stStatus.lateNightMinutes,
                            ),
                          }),
                          backgroundColor: tone.container,
                          foregroundColor: tone.onContainer,
                        ),
                      if (avg7Minutes != null)
                        _StMetricPill(
                          icon: Icons.bar_chart_rounded,
                          label: l10n.tf('st_7d_avg_chip', {
                            'avg':
                                UnitConverter.formatSleepDuration(avg7Minutes),
                          }),
                          backgroundColor: scheme.surfaceContainerHighest,
                          foregroundColor: scheme.onSurfaceVariant,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.t('st_auto_saved_note'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Controls & Android Usage Access Permission
          SectionHeader(
            title: l10n.t('st_controls_section'),
            padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          DaylogStaggeredReveal(
            index: 2,
            child: ExpressiveGroup(
              surfaceColor: scheme.surfaceContainerLow,
              children: [
                SwitchListTile(
                  secondary: ExpressiveIconBadge(
                    icon: Icons.phone_android_rounded,
                    backgroundColor: tone.container,
                    foregroundColor: tone.onContainer,
                  ),
                  title: Text(l10n.t('st_auto_toggle_title')),
                  subtitle: Text(l10n.t('st_auto_toggle_sub')),
                  value: stStatus.enabled && stStatus.hasPermission,
                  onChanged: (val) => _onToggleTracking(val),
                ),
                if (!stStatus.hasPermission)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.t('st_permission_guide'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 10),
                        FilledButton.tonalIcon(
                          onPressed: () => _onToggleTracking(true),
                          icon: const Icon(
                            Icons.admin_panel_settings_outlined,
                            size: 18,
                          ),
                          label: Text(l10n.t('st_open_usage_settings')),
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
                            l10n.t('st_daily_ref_label'),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            UnitConverter.formatSleepDuration(targetMinutes),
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
                        value: targetMinutes.clamp(60, 600).toDouble(),
                        min: 60,
                        max: 600,
                        divisions: 18,
                        activeColor: tone.accent,
                        onChanged: (v) {
                          final rounded = ((v / 30).round() * 30);
                          ref
                              .read(userPreferencesProvider.notifier)
                              .setTargetScreenTimeMinutes(rounded);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 4. Top Apps Today (only when actively tracking and apps exist)
          if (stStatus.topApps.isNotEmpty) ...[
            SectionHeader(
              title: l10n.t('st_top_apps_section'),
              padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
            ),
            DaylogStaggeredReveal(
              index: 3,
              child: ExpressiveSurface(
                color: scheme.surfaceContainerLow,
                showBorder: true,
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    for (var i = 0; i < stStatus.topApps.length; i++) ...[
                      _TopAppRow(
                        app: stStatus.topApps[i],
                        maxMinutes: stStatus.topApps.first.minutes,
                        accentColor: tone.accent,
                        trackColor: tone.container.withValues(alpha: 0.55),
                      ),
                      if (i < stStatus.topApps.length - 1)
                        const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            ),
          ],

          // 5. Last 7 Days Bar Chart
          SectionHeader(
            title: l10n.t('st_last_7_days'),
            padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
          ),
          DaylogStaggeredReveal(
            index: 4,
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
                      child: _SevenDayScreenTimeChart(
                        days: last7Days,
                        values: last7Minutes,
                        referenceMinutes: targetMinutes,
                        accentColor: tone.accent,
                        mutedColor: scheme.surfaceContainerHighest,
                        labelColor: scheme.onSurfaceVariant,
                        locale: prefs.language.code,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.t('st_chart_honest_note'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 6. Recent Daily Screen Time History
          SectionHeader(
            title: l10n.t('st_history_section'),
            padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
          ),
          if (stHistory.isEmpty)
            ExpressiveSurface(
              color: scheme.surfaceContainerLow,
              showBorder: true,
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  ExpressiveIconBadge(
                    icon: Icons.phone_android_rounded,
                    backgroundColor: tone.container,
                    foregroundColor: tone.onContainer,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      l10n.t('st_history_empty'),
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
                for (final item in stHistory)
                  ListTile(
                    leading: ExpressiveIconBadge(
                      icon: Icons.phone_android_rounded,
                      backgroundColor: tone.container,
                      foregroundColor: tone.onContainer,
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
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          UnitConverter.formatSleepDuration(item.minutes),
                          style: AppTypography.tabular(
                            theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: scheme.onSurface,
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

class _ScreenTimeRing extends StatelessWidget {
  const _ScreenTimeRing({
    required this.progress,
    required this.minutes,
    required this.accentColor,
    required this.trackColor,
  });

  final double progress;
  final int minutes;
  final Color accentColor;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final duration = DaylogMotion.resolveDuration(context, DaylogMotion.rings);
    final label =
        minutes > 0 ? UnitConverter.formatSleepDuration(minutes) : '0m';

    return SizedBox(
      width: 176,
      height: 176,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: progress),
        duration: duration,
        curve: DaylogMotion.emphasizedDecelerate,
        builder: (context, animatedProgress, _) {
          return CustomPaint(
            painter: _ScreenTimeRingPainter(
              progress: animatedProgress,
              accentColor: accentColor,
              trackColor: trackColor,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.phone_android_rounded,
                    size: 24,
                    color: accentColor,
                  ),
                  const SizedBox(height: 4),
                  DaylogAnimatedMetricText(
                    text: label,
                    style: AppTypography.tabular(
                      theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ),
                  Text(
                    context.l10n.t('st_ring_subtitle'),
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

class _ScreenTimeRingPainter extends CustomPainter {
  const _ScreenTimeRingPainter({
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
      final sweep = progress.clamp(0.0, 1.0) * 2 * math.pi;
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
  bool shouldRepaint(covariant _ScreenTimeRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.trackColor != trackColor;
  }
}

class _TopAppRow extends StatelessWidget {
  const _TopAppRow({
    required this.app,
    required this.maxMinutes,
    required this.accentColor,
    required this.trackColor,
  });

  final ScreenTimeAppUsage app;
  final int maxMinutes;
  final Color accentColor;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ratio =
        maxMinutes > 0 ? (app.minutes / maxMinutes).clamp(0.05, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                app.appName,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              UnitConverter.formatSleepDuration(app.minutes),
              style: AppTypography.tabular(
                theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: accentColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            backgroundColor: trackColor,
            valueColor: AlwaysStoppedAnimation(accentColor),
          ),
        ),
      ],
    );
  }
}

class _StMetricPill extends StatelessWidget {
  const _StMetricPill({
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

class _SevenDayScreenTimeChart extends StatelessWidget {
  const _SevenDayScreenTimeChart({
    required this.days,
    required this.values,
    required this.referenceMinutes,
    required this.accentColor,
    required this.mutedColor,
    required this.labelColor,
    required this.locale,
  });

  final List<DateTime> days;
  final List<int?> values;
  final int referenceMinutes;
  final Color accentColor;
  final Color mutedColor;
  final Color labelColor;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final maxMin = values.whereType<int>().fold<int>(
          referenceMinutes,
          (prev, el) => el > prev ? el : prev,
        );
    final maxHours = ((maxMin / 60.0).ceil()).clamp(2, 24).toDouble();

    return BarChart(
      BarChartData(
        maxY: maxHours,
        minY: 0,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxHours / 4,
          getDrawingHorizontalLine: (value) => FlLine(
            color: labelColor.withValues(alpha: 0.12),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(
              y: referenceMinutes / 60.0,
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
              reservedSize: 34,
              interval: maxHours / 2,
              getTitlesWidget: (val, meta) {
                if (val == 0) return const SizedBox.shrink();
                final label = val == val.roundToDouble()
                    ? '${val.toInt()}h'
                    : '${val.toStringAsFixed(1)}h';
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
                UnitConverter.formatSleepDuration(raw),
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
                  toY: (values[i] ?? 0) / 60.0,
                  width: 18,
                  color: values[i] == null
                      ? mutedColor
                      : accentColor.withValues(alpha: 0.85),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: maxHours,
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
