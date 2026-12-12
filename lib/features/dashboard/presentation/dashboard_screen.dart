import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/user_preferences.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../../shared/widgets/metric_pill.dart';
import '../../journal/data/journal_repository.dart';
import '../../settings/data/preferences_repository.dart';
import '../domain/dashboard_summary.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recordsAsync = ref.watch(allRecordsProvider);
    final habitsAsync = ref.watch(activeHabitsProvider);
    final prefs = ref.watch(userPreferencesProvider);
    final now = DateTime.now();
    final todayKey = DaylogDateUtils.toDateKey(now);

    return Scaffold(
      body: SafeArea(
        child: recordsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: AppSpacing.pagePadding,
              child: EmptyStateView(
                icon: Icons.error_outline_rounded,
                title: 'Could not load journal',
                message:
                    'There was a problem reading your local database: $error',
                actionLabel: 'Retry',
                onAction: () => ref.invalidate(allRecordsProvider),
              ),
            ),
          ),
          data: (records) {
            final summary = DashboardSummary.fromRecords(records, now: now);
            final activeHabitCount = habitsAsync.valueOrNull?.length ?? 0;

            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  sliver: SliverList.list(
                    children: [
                      _GreetingHeader(now: now),
                      const SizedBox(height: 18),
                      _TodayHeroPanel(
                        todayRecord: summary.todayRecord,
                        activeHabitCount: activeHabitCount,
                        prefs: prefs,
                        onOpenTodayJournal: () => context.go('/journal'),
                        onQuickAddWater: () async {
                          final step = UnitConverter.quickHydrationStepMl(
                              prefs.hydrationUnit);
                          await ref
                              .read(journalRepositoryProvider)
                              .addHydration(todayKey, step);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Added ${UnitConverter.quickHydrationStepLabel(prefs.hydrationUnit).replaceFirst('+', '')} to today\'s log',
                                  ),
                                ),
                              );
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      _SevenDayOverviewStrip(summary: summary),
                      if (summary.totalEntriesCount > 0) ...[
                        const SectionHeader(
                          title: 'Highlights',
                          subtitle: 'From your recorded entries',
                        ),
                        _HighlightsGroup(
                          summary: summary,
                          onOpenDate: (dateKey) =>
                              context.push('/entry/$dateKey'),
                        ),
                      ],
                      SectionHeader(
                        title: 'Recent entries',
                        trailing: summary.recentRecords.isNotEmpty
                            ? TextButton(
                                onPressed: () => context.go('/history'),
                                child: const Text('See history'),
                              )
                            : null,
                      ),
                      if (summary.recentRecords.isEmpty)
                        EmptyStateView(
                          icon: Icons.auto_stories_outlined,
                          title: 'Your journal starts here',
                          message:
                              'Record sleep, mood, hydration, movement, or a short note at your own pace. Everything stays private on this device.',
                          actionLabel: 'Create first entry',
                          onAction: () => context.go('/journal'),
                          compact: true,
                        )
                      else
                        ExpressiveGroup(
                          children: [
                            for (final record in summary.recentRecords)
                              _RecentEntryRow(
                                record: record,
                                prefs: prefs,
                                onTap: () =>
                                    context.push('/entry/${record.dateKey}'),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _GreetingHeader extends StatelessWidget {
  const _GreetingHeader({required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            DaylogDateUtils.formatHeaderDate(now),
            style: theme.textTheme.labelLarge?.copyWith(
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            DaylogDateUtils.greetingForHour(now.hour),
            style: theme.textTheme.headlineMedium,
          ),
        ],
      ),
    );
  }
}

class _TodayHeroPanel extends StatelessWidget {
  const _TodayHeroPanel({
    required this.todayRecord,
    required this.activeHabitCount,
    required this.prefs,
    required this.onOpenTodayJournal,
    required this.onQuickAddWater,
  });

  final DailyRecord? todayRecord;
  final int activeHabitCount;
  final UserPreferences prefs;
  final VoidCallback onOpenTodayJournal;
  final VoidCallback onQuickAddWater;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasEntry = todayRecord != null && todayRecord!.hasAnyContent;

    return ExpressiveSurface(
      radius: AppShapes.heroRadius,
      color: hasEntry ? scheme.primaryContainer : scheme.surfaceContainerHigh,
      showBorder: false,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: hasEntry
                      ? scheme.onPrimaryContainer.withValues(alpha: 0.12)
                      : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      hasEntry
                          ? Icons.check_circle_rounded
                          : Icons.edit_calendar_rounded,
                      size: 16,
                      color:
                          hasEntry ? scheme.onPrimaryContainer : scheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      hasEntry ? 'Logged today' : 'No entry yet today',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: hasEntry
                            ? scheme.onPrimaryContainer
                            : scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (todayRecord?.mood != null)
                Icon(
                  todayRecord!.mood!.icon,
                  size: 28,
                  color: hasEntry ? scheme.onPrimaryContainer : scheme.primary,
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            hasEntry
                ? 'Today\'s journal is underway'
                : 'Check in with your day',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: hasEntry ? scheme.onPrimaryContainer : scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasEntry
                ? '${todayRecord!.recordedFieldCount} ${todayRecord!.recordedFieldCount == 1 ? 'detail' : 'details'} recorded so far. You can add or update anytime.'
                : 'Log only what matters today — sleep, mood, movement, hydration, or a quick note.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: hasEntry
                  ? scheme.onPrimaryContainer.withValues(alpha: 0.85)
                  : scheme.onSurfaceVariant,
            ),
          ),
          if (hasEntry) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (todayRecord!.mood != null)
                  MetricPill(
                    icon: todayRecord!.mood!.icon,
                    label: todayRecord!.mood!.label,
                    backgroundColor: scheme.surface.withValues(alpha: 0.85),
                    foregroundColor: scheme.onSurface,
                  ),
                if (todayRecord!.sleepMinutes != null)
                  MetricPill(
                    icon: Icons.bedtime_rounded,
                    label: UnitConverter.formatSleepDuration(
                      todayRecord!.sleepMinutes!,
                    ),
                    backgroundColor: scheme.surface.withValues(alpha: 0.85),
                    foregroundColor: scheme.onSurface,
                  ),
                if (todayRecord!.hydrationMl != null &&
                    todayRecord!.hydrationMl! > 0)
                  MetricPill(
                    icon: Icons.water_drop_rounded,
                    label: UnitConverter.formatHydration(
                      todayRecord!.hydrationMl!,
                      prefs.hydrationUnit,
                    ),
                    backgroundColor: scheme.surface.withValues(alpha: 0.85),
                    foregroundColor: scheme.onSurface,
                  ),
                if (todayRecord!.totalActivityMinutes > 0)
                  MetricPill(
                    icon: Icons.directions_walk_rounded,
                    label:
                        '${UnitConverter.formatActivityDuration(todayRecord!.totalActivityMinutes)} · ~${todayRecord!.totalActivityCalories} kcal',
                    backgroundColor: scheme.surface.withValues(alpha: 0.85),
                    foregroundColor: scheme.onSurface,
                  ),
                if (todayRecord!.foodLogs.isNotEmpty)
                  MetricPill(
                    icon: Icons.restaurant_rounded,
                    label: '~${todayRecord!.totalFoodCalories} kcal in',
                    backgroundColor: scheme.surface.withValues(alpha: 0.85),
                    foregroundColor: scheme.onSurface,
                  ),
                if (todayRecord!.completedHabitIds.isNotEmpty)
                  MetricPill(
                    icon: Icons.task_alt_rounded,
                    label: activeHabitCount > 0
                        ? '${todayRecord!.completedHabitIds.length}/$activeHabitCount habits'
                        : '${todayRecord!.completedHabitIds.length} habits',
                    backgroundColor: scheme.surface.withValues(alpha: 0.85),
                    foregroundColor: scheme.onSurface,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: onOpenTodayJournal,
                style: hasEntry
                    ? FilledButton.styleFrom(
                        backgroundColor: scheme.onPrimaryContainer,
                        foregroundColor: scheme.primaryContainer,
                      )
                    : null,
                icon: Icon(
                  hasEntry ? Icons.edit_rounded : Icons.add_rounded,
                ),
                label:
                    Text(hasEntry ? 'Edit today\'s log' : 'Start today\'s log'),
              ),
              OutlinedButton.icon(
                onPressed: onQuickAddWater,
                style: OutlinedButton.styleFrom(
                  backgroundColor: hasEntry
                      ? scheme.surface.withValues(alpha: 0.55)
                      : scheme.surfaceContainerLow,
                  foregroundColor: scheme.onSurface,
                  side: BorderSide.none,
                ),
                icon: const Icon(Icons.water_drop_outlined, size: 18),
                label: Text(
                  UnitConverter.quickHydrationStepLabel(prefs.hydrationUnit),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SevenDayOverviewStrip extends StatelessWidget {
  const _SevenDayOverviewStrip({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ExpressiveSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.date_range_rounded,
                size: 16,
                color: scheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'Last 7 days',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _OverviewMetric(
                  icon: Icons.event_available_rounded,
                  value: '${summary.last7DaysLoggedCount}/7',
                  label: 'Logged',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _OverviewMetric(
                  icon: Icons.bedtime_rounded,
                  value: summary.last7DaysAvgSleepMinutes != null
                      ? UnitConverter.formatSleepDuration(
                          summary.last7DaysAvgSleepMinutes!,
                        )
                      : '—',
                  label: summary.last7DaysSleepSampleCount > 0
                      ? 'Avg sleep (${summary.last7DaysSleepSampleCount}d)'
                      : 'Avg sleep',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _OverviewMetric(
                  icon: Icons.directions_walk_rounded,
                  value: summary.last7DaysTotalActivityMinutes > 0
                      ? UnitConverter.formatActivityDuration(
                          summary.last7DaysTotalActivityMinutes,
                        )
                      : '—',
                  label: summary.last7DaysActiveDaysCount > 0
                      ? 'Active (${summary.last7DaysActiveDaysCount}d)'
                      : 'Activity',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OverviewMetric extends StatelessWidget {
  const _OverviewMetric({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: scheme.primary),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppTypography.tabular(
              theme.textTheme.titleMedium?.copyWith(color: scheme.onSurface),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _HighlightsGroup extends StatelessWidget {
  const _HighlightsGroup({
    required this.summary,
    required this.onOpenDate,
  });

  final DashboardSummary summary;
  final ValueChanged<String> onOpenDate;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];

    if (summary.longestSleepRecord != null) {
      final longest = summary.longestSleepRecord!;
      items.add(
        ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          leading: const _HighlightIcon(icon: Icons.bedtime_rounded),
          title: Text(
            'Longest recorded sleep: ${UnitConverter.formatSleepDuration(longest.minutes)}',
          ),
          subtitle: Text(
            DaylogDateUtils.formatFriendlyDate(
              DaylogDateUtils.parseDateKey(longest.dateKey),
            ),
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => onOpenDate(longest.dateKey),
        ),
      );
    }

    if (summary.mostFrequentMood30d != null) {
      final mood = summary.mostFrequentMood30d!;
      items.add(
        ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          leading: _HighlightIcon(icon: mood.icon),
          title: Text('Most frequent mood (30d): ${mood.label}'),
          subtitle: Text(
            'Based on ${summary.mood30dSampleCount} recorded ${summary.mood30dSampleCount == 1 ? 'day' : 'days'}',
          ),
        ),
      );
    }

    items.add(
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        leading: const _HighlightIcon(icon: Icons.calendar_month_rounded),
        title: Text(
          '${summary.totalEntriesCount} ${summary.totalEntriesCount == 1 ? 'day' : 'days'} recorded in Daylog',
        ),
        subtitle: Text(
          summary.activeDays30d > 0
              ? '${summary.activeDays30d} active ${summary.activeDays30d == 1 ? 'day' : 'days'} in the last 30 days'
              : 'All stored locally on your device',
        ),
      ),
    );

    return ExpressiveGroup(children: items);
  }
}

class _HighlightIcon extends StatelessWidget {
  const _HighlightIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, size: 20, color: scheme.onSecondaryContainer),
    );
  }
}

class _RecentEntryRow extends StatelessWidget {
  const _RecentEntryRow({
    required this.record,
    required this.prefs,
    required this.onTap,
  });

  final DailyRecord record;
  final UserPreferences prefs;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final chips = <(IconData, String)>[
      if (record.sleepMinutes != null)
        (
          Icons.bedtime_rounded,
          UnitConverter.formatSleepDuration(record.sleepMinutes!),
        ),
      if (record.totalActivityMinutes > 0)
        (
          Icons.directions_walk_rounded,
          UnitConverter.formatActivityDuration(record.totalActivityMinutes),
        ),
      if (record.foodLogs.isNotEmpty)
        (Icons.restaurant_rounded, '~${record.totalFoodCalories} kcal'),
      if (record.hydrationMl != null && record.hydrationMl! > 0)
        (
          Icons.water_drop_rounded,
          UnitConverter.formatHydration(
            record.hydrationMl!,
            prefs.hydrationUnit,
          ),
        ),
      if (record.completedHabitIds.isNotEmpty)
        (
          Icons.task_alt_rounded,
          '${record.completedHabitIds.length} ${record.completedHabitIds.length == 1 ? 'habit' : 'habits'}',
        ),
    ];

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: record.mood != null
                    ? record.mood!.accentColor(scheme).withValues(alpha: 0.14)
                    : scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                record.mood?.icon ?? Icons.book_outlined,
                color: record.mood != null
                    ? record.mood!.accentColor(scheme)
                    : scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          DaylogDateUtils.formatFriendlyDate(record.date),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      if (record.mood != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: record.mood!
                                .accentColor(scheme)
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            record.mood!.label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: record.mood!.accentColor(scheme),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (chips.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        for (final chip in chips.take(4))
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                chip.$1,
                                size: 13,
                                color: scheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                chip.$2,
                                style: AppTypography.tabular(
                                  theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                  if (record.notes != null &&
                      record.notes!.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      record.notes!.trim(),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.chevron_right_rounded,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
