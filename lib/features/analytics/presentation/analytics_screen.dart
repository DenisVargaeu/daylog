import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/motion/daylog_motion.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/section_colors.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../shared/models/book_item.dart';
import '../../../shared/models/caffeine_and_tags.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/widgets/daily_target_rings.dart';
import '../../../shared/widgets/daylog_motion_widgets.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/expressive_loading_screen.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../../shared/widgets/expressive_transitions.dart';
import '../../journal/data/journal_repository.dart';
import '../../settings/data/preferences_repository.dart';
import '../../settings/presentation/daily_targets_sheet.dart';
import '../domain/analytics_calculator.dart';
import '../domain/insights_calculator.dart';
import '../domain/reading_analytics.dart';
import '../domain/weight_goal_calculator.dart';
import 'widgets/analytics_charts.dart';
import 'widgets/insights_section.dart';
import 'widgets/reading_analytics_section.dart';
import 'widgets/weight_goal_widgets.dart';

enum _AnalyticsCategory {
  all('analytics_cat_all', Icons.dashboard_outlined),
  sleep('analytics_cat_sleep', Icons.bedtime_outlined),
  energy('analytics_cat_energy', Icons.directions_walk_rounded),
  mood('analytics_cat_mood', Icons.mood_outlined),
  reading('analytics_cat_reading', Icons.menu_book_rounded),
  habits('analytics_cat_habits', Icons.task_alt_rounded);

  const _AnalyticsCategory(this.labelKey, this.icon);
  final String labelKey;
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
  int _slideDirection = 1;

  void _changeRange(AnalyticsRange next) {
    setState(() {
      _slideDirection = next.index >= _range.index ? 1 : -1;
      _range = next;
      _periodOffset = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final recordsAsync = ref.watch(allRecordsProvider);
    final habitsAsync = ref.watch(activeHabitsProvider);
    final booksAsync = ref.watch(allBooksProvider);
    final prefs = ref.watch(userPreferencesProvider);
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('analytics_title')),
      ),
      body: recordsAsync.when(
        loading: () =>
            ExpressiveLoadingView(label: l10n.t('analytics_loading')),
        error: (e, _) => Center(
          child: Padding(
            padding: AppSpacing.pagePadding,
            child: EmptyStateView(
              icon: Icons.error_outline_rounded,
              title: l10n.t('analytics_error_title'),
              message: e.toString(),
              actionLabel: l10n.t('common_retry'),
              onAction: () => ref.invalidate(allRecordsProvider),
            ),
          ),
        ),
        data: (records) {
          final habits = habitsAsync.valueOrNull ?? const <HabitDefinition>[];
          final books = booksAsync.valueOrNull ?? const <BookItem>[];
          final snapshot = AnalyticsCalculator.compute(
            allRecords: records,
            activeHabits: habits,
            range: _range,
            periodOffset: _periodOffset,
          );
          final readingSnapshot = ReadingAnalyticsCalculator.compute(
            allRecords: records,
            allBooks: books,
            analyticsSnapshot: snapshot,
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
                      ButtonSegment(
                        value: r,
                        label: Text(l10n.analyticsRangeLabel(r)),
                      ),
                  ],
                  selected: {_range},
                  onSelectionChanged: (s) => _changeRange(s.first),
                ),
              ),
              const SizedBox(height: 12),

              // Window navigation bar
              ExpressiveSurface(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                color: scheme.surfaceContainerLow,
                child: Row(
                  children: [
                    IconButton.filledTonal(
                      onPressed: () => setState(() {
                        _slideDirection = -1;
                        _periodOffset -= 1;
                      }),
                      tooltip: l10n.t('analytics_prev_period'),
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
                            l10n.tf('analytics_days_logged', {
                              'logged': snapshot.loggedDaysCount,
                              'total': snapshot.totalCalendarDays,
                            }),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: _periodOffset >= 0
                          ? null
                          : () => setState(() {
                                _slideDirection = 1;
                                _periodOffset += 1;
                              }),
                      tooltip: l10n.t('analytics_next_period'),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (records.isEmpty && !readingSnapshot.hasBooks)
                EmptyStateView(
                  icon: Icons.insights_rounded,
                  title: l10n.t('analytics_no_trends_title'),
                  message: l10n.t('analytics_no_trends_body'),
                  actionLabel: l10n.t('home_create_first_entry'),
                  onAction: () => context.go('/journal'),
                )
              else if (snapshot.loggedDaysCount == 0 &&
                  !readingSnapshot.hasBooks)
                EmptyStateView(
                  icon: Icons.calendar_today_outlined,
                  title: l10n.t('analytics_no_period_title'),
                  message: l10n.t('analytics_no_period_body'),
                  actionLabel: _periodOffset != 0
                      ? l10n.t('analytics_jump_current')
                      : null,
                  onAction: _periodOffset != 0
                      ? () => setState(() => _periodOffset = 0)
                      : null,
                  compact: true,
                )
              else ...[
                // Summary grid
                if (snapshot.loggedDaysCount > 0) ...[
                  _AnalyticsSummaryStrip(snapshot: snapshot),
                  const SizedBox(height: 14),
                ],

                // Category focus filter chips for effortless scanning
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final cat in _AnalyticsCategory.values)
                        Builder(
                          builder: (context) {
                            final brightness = theme.brightness;
                            final catTone = switch (cat) {
                              _AnalyticsCategory.all => null,
                              _AnalyticsCategory.sleep =>
                                SectionColors.sleep(brightness),
                              _AnalyticsCategory.energy =>
                                SectionColors.activity(brightness),
                              _AnalyticsCategory.mood =>
                                SectionColors.mood(brightness),
                              _AnalyticsCategory.reading =>
                                SectionColors.reading(brightness),
                              _AnalyticsCategory.habits =>
                                SectionColors.habits(brightness),
                            };
                            final selected = _category == cat;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                selected: selected,
                                showCheckmark: false,
                                selectedColor: catTone?.container,
                                avatar: Icon(
                                  cat.icon,
                                  size: 16,
                                  color: selected
                                      ? (catTone?.onContainer ??
                                          scheme.onSecondaryContainer)
                                      : (catTone?.accent ??
                                          scheme.onSurfaceVariant),
                                ),
                                labelStyle:
                                    theme.textTheme.labelLarge?.copyWith(
                                  color: selected
                                      ? (catTone?.onContainer ??
                                          scheme.onSecondaryContainer)
                                      : scheme.onSurface,
                                ),
                                label: Text(l10n.t(cat.labelKey)),
                                onSelected: (_) => setState(() {
                                  _slideDirection =
                                      cat.index >= _category.index ? 1 : -1;
                                  _category = cat;
                                }),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                ExpressiveSlideSwitcher(
                  transitionDirection: _slideDirection,
                  child: Column(
                    key: ValueKey(
                        '${_category.name}_${_range.name}_$_periodOffset'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Reading progress section (shown in Reading tab or All when books exist)
                      if (_category == _AnalyticsCategory.reading ||
                          (_category == _AnalyticsCategory.all &&
                              readingSnapshot.hasBooks)) ...[
                        DaylogChartReveal(
                          delayIndex: 0,
                          child: ReadingAnalyticsSection(
                            readingSnapshot: readingSnapshot,
                          ),
                        ),
                        if (_category == _AnalyticsCategory.all &&
                            snapshot.loggedDaysCount > 0)
                          const SizedBox(height: 14),
                      ],

                      if (snapshot.loggedDaysCount > 0) ...[
                        // Period average concentric rings (All tab when daily targets enabled)
                        if (_category == _AnalyticsCategory.all &&
                            prefs.dailyTargetsEnabled) ...[
                          DaylogChartReveal(
                            delayIndex: 1,
                            child: DailyTargetsRingsSection(
                              title: l10n.t('targets_period_title'),
                              subtitle: l10n.t('targets_period_sub'),
                              rings: buildDailyTargetRings(
                                context: context,
                                prefs: prefs,
                                hydrationMl: snapshot.avgHydrationMl,
                                sleepMinutes: snapshot.avgSleepMinutes,
                                activityMinutes: snapshot.avgActiveDayMinutes,
                              ),
                              onEditTargets: () =>
                                  DailyTargetsSheet.show(context),
                            ),
                          ),
                          const FlatSectionDivider(height: 28),
                        ],

                        // Sleep chart
                        if (_category == _AnalyticsCategory.all ||
                            _category == _AnalyticsCategory.sleep) ...[
                          DaylogChartReveal(
                            delayIndex: 2,
                            child: SleepTrendChart(
                              snapshot: snapshot,
                              targetSleepMinutes: prefs.dailyTargetsEnabled
                                  ? prefs.targetSleepMinutes
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],

                        // Activity & Energy charts
                        if (_category == _AnalyticsCategory.all ||
                            _category == _AnalyticsCategory.energy) ...[
                          DaylogChartReveal(
                            delayIndex: 3,
                            child: ActivityTrendChart(
                              snapshot: snapshot,
                              targetActivityMinutes: prefs.dailyTargetsEnabled
                                  ? prefs.targetActivityMinutes
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (snapshot.foodDaysCount > 0 ||
                              snapshot.burnedDaysCount > 0 ||
                              _category == _AnalyticsCategory.energy) ...[
                            DaylogChartReveal(
                              delayIndex: 4,
                              child: EnergyEstimateChart(snapshot: snapshot),
                            ),
                            const SizedBox(height: 14),
                          ],
                        ],

                        // Mood chart & distribution
                        if (_category == _AnalyticsCategory.all ||
                            _category == _AnalyticsCategory.mood) ...[
                          DaylogChartReveal(
                            delayIndex: 4,
                            child: MoodAnalyticsCard(snapshot: snapshot),
                          ),
                          const SizedBox(height: 14),
                        ],

                        // Offline Patterns & Correlations (100% local, missing-data-safe)
                        if (_category == _AnalyticsCategory.all) ...[
                          DaylogChartReveal(
                            delayIndex: 3,
                            child: OfflineInsightsCard(
                              snapshot: OfflineInsightsCalculator.calculate(
                                records: records,
                                prefs: prefs,
                              ),
                              prefs: prefs,
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],

                        // Caffeine & Day Tags breakdown (shown when recorded)
                        if ((_category == _AnalyticsCategory.all ||
                                _category == _AnalyticsCategory.sleep ||
                                _category == _AnalyticsCategory.mood) &&
                            (snapshot.caffeineDaysCount > 0 ||
                                snapshot.tagBreakdown.isNotEmpty)) ...[
                          DaylogChartReveal(
                            delayIndex: 4,
                            child: _CaffeineAndTagsAnalyticsCard(
                              snapshot: snapshot,
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],

                        // Hydration, Weight & Habits
                        if (_category == _AnalyticsCategory.all ||
                            _category == _AnalyticsCategory.habits) ...[
                          DaylogChartReveal(
                            delayIndex: 5,
                            child: HydrationTrendChart(
                              snapshot: snapshot,
                              unit: prefs.hydrationUnit,
                              targetHydrationMl: prefs.dailyTargetsEnabled
                                  ? prefs.targetHydrationMl
                                  : null,
                            ),
                          ),
                          Builder(
                            builder: (context) {
                              final weightGoalProjection =
                                  WeightGoalCalculator.calculate(
                                prefs: prefs,
                                records: records,
                              );
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (snapshot.weightDaysCount > 0) ...[
                                    const SizedBox(height: 14),
                                    DaylogChartReveal(
                                      delayIndex: 5,
                                      child: WeightLogChart(
                                        snapshot: snapshot,
                                        unit: prefs.weightUnit,
                                        targetWeightKg:
                                            weightGoalProjection.targetWeightKg,
                                      ),
                                    ),
                                  ],
                                  if (weightGoalProjection.isActive) ...[
                                    const SizedBox(height: 14),
                                    DaylogChartReveal(
                                      delayIndex: 5,
                                      child: WeightGoalProjectionCard(
                                        projection: weightGoalProjection,
                                        prefs: prefs,
                                        onConfigure: () =>
                                            WeightGoalSheet.show(context),
                                      ),
                                    ),
                                  ] else if (snapshot.weightDaysCount > 0) ...[
                                    const SizedBox(height: 14),
                                    DaylogChartReveal(
                                      delayIndex: 5,
                                      child: WeightGoalPromptCard(
                                        onConfigure: () =>
                                            WeightGoalSheet.show(context),
                                      ),
                                    ),
                                  ],
                                ],
                              );
                            },
                          ),
                          Builder(
                            builder: (context) {
                              final latestWeight =
                                  ref.watch(latestWeightProvider);
                              final latestHeight =
                                  ref.watch(latestHeightProvider).valueOrNull;
                              final latestBmi = UnitConverter.calculateBmi(
                                weightKg: latestWeight?.weightKg,
                                heightCm: latestHeight?.heightCm,
                              );
                              if (latestBmi == null) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 14),
                                child: _AnalyticsBmiCard(
                                  bmi: latestBmi,
                                  weightLabel: UnitConverter.formatWeight(
                                    latestWeight!.weightKg,
                                    prefs.weightUnit,
                                  ),
                                  heightLabel: UnitConverter.formatHeight(
                                    latestHeight!.heightCm,
                                    prefs.heightUnit,
                                  ),
                                ),
                              );
                            },
                          ),
                          if (snapshot.habitStats.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            _HabitConsistencyCard(snapshot: snapshot),
                          ],
                        ],
                      ],
                    ],
                  ),
                ),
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
    final l10n = context.l10n;
    final brightness = Theme.of(context).brightness;
    final sleepTone = SectionColors.sleep(brightness);
    final activityTone = SectionColors.activity(brightness);
    final moodTone = SectionColors.mood(brightness);
    final foodTone = SectionColors.food(brightness);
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
                label: l10n.t('home_avg_sleep'),
                caption: snapshot.sleepDaysCount > 0
                    ? l10n.daysCount(snapshot.sleepDaysCount)
                    : l10n.t('common_not_logged'),
                surfaceColor: sleepTone.container,
                foregroundColor: sleepTone.onContainer,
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
                label: l10n.t('home_active_time'),
                caption: snapshot.activeDaysCount > 0
                    ? l10n.daysCount(snapshot.activeDaysCount)
                    : l10n.t('common_not_logged'),
                surfaceColor: activityTone.container,
                foregroundColor: activityTone.onContainer,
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
                label: l10n.t('home_bento_mood'),
                caption: snapshot.moodDaysCount > 0
                    ? l10n.daysCount(snapshot.moodDaysCount)
                    : l10n.t('common_not_logged'),
                surfaceColor: moodTone.container,
                foregroundColor: moodTone.onContainer,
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
                    ? l10n.t('energy_intake')
                    : l10n.t('home_total_entries'),
                caption: snapshot.avgFoodCalories != null
                    ? l10n.daysCount(snapshot.foodDaysCount)
                    : l10n.t('analytics_recorded_only_note'),
                surfaceColor: foodTone.container,
                foregroundColor: foodTone.onContainer,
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(AppShapes.containerRadius),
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
          DaylogAnimatedMetricText(
            text: value,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w700,
            ),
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
    final habitsTone = SectionColors.habits(theme.brightness);

    return ExpressiveSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressiveIconBadge(
                icon: Icons.task_alt_rounded,
                backgroundColor: habitsTone.container,
                foregroundColor: habitsTone.onContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.l10n.t('analytics_habit_consistency'),
                        style: theme.textTheme.titleMedium),
                    Text(
                      context.l10n.daysCount(snapshot.loggedDaysCount),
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
                Icon(stat.habit.icon, size: 18, color: habitsTone.accent),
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
              activeColor: habitsTone.accent,
            ),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class _AnalyticsBmiCard extends StatelessWidget {
  const _AnalyticsBmiCard({
    required this.bmi,
    required this.weightLabel,
    required this.heightLabel,
  });

  final double bmi;
  final String weightLabel;
  final String heightLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bodyTone = SectionColors.body(theme.brightness);
    final category = UnitConverter.adultBmiCategory(bmi);

    return ExpressiveSurface(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressiveIconBadge(
                icon: Icons.calculate_outlined,
                backgroundColor: bodyTone.container,
                foregroundColor: bodyTone.onContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.t('bmi_title'),
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      l10n.tf('bmi_analytics_sub', {
                        'weight': weightLabel,
                        'height': heightLabel,
                      }),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              DaylogAnimatedNumber(
                value: bmi,
                builder: (context, animatedBmi) => Text(
                  '${UnitConverter.formatBmi(animatedBmi)} kg/m²',
                  style: AppTypography.tabular(
                    theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: bodyTone.accent,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DaylogAnimatedBmiBar(bmi: bmi, accentColor: bodyTone.accent),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AnimatedSwitcher(
                duration: DaylogMotion.resolveDuration(
                  context,
                  DaylogMotion.standard,
                ),
                child: Container(
                  key: ValueKey(category),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: bodyTone.container,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${l10n.adultBmiCategoryLabel(category)} (${category.rangeLabel})',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: bodyTone.onContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Text(
                l10n.t('bmi_adults_only_badge'),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.t('bmi_disclaimer'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CaffeineAndTagsAnalyticsCard extends StatelessWidget {
  const _CaffeineAndTagsAnalyticsCard({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final foodTone = SectionColors.food(theme.brightness);
    final moodTone = SectionColors.mood(theme.brightness);
    final sleepTone = SectionColors.sleep(theme.brightness);

    final hasCaffeine = snapshot.caffeineDaysCount > 0;
    final hasSleepCompare = snapshot.avgSleepWithLateCaffeineMinutes != null &&
        snapshot.avgSleepWithoutLateCaffeineMinutes != null;
    final topTags = snapshot.tagBreakdown.take(8).toList();
    final maxTagCount = topTags.isEmpty ? 1 : topTags.first.count;

    return ExpressiveSurface(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressiveIconBadge(
                icon: hasCaffeine ? Icons.coffee_rounded : Icons.sell_outlined,
                backgroundColor:
                    hasCaffeine ? foodTone.container : moodTone.container,
                foregroundColor:
                    hasCaffeine ? foodTone.onContainer : moodTone.onContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.t('analytics_caff_tags_title'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (hasCaffeine) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: foodTone.container.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.t('analytics_caff_avg'),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: foodTone.onContainer.withValues(alpha: 0.85),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '~${snapshot.avgCaffeineMg} mg',
                          style: AppTypography.tabular(
                            theme.textTheme.titleMedium?.copyWith(
                              color: foodTone.onContainer,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          '${l10n.daysCount(snapshot.caffeineDaysCount)} · ${snapshot.totalCaffeineDrinks}×',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: foodTone.onContainer.withValues(alpha: 0.78),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.t('analytics_caff_late_days'),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.daysCount(snapshot.lateCaffeineDaysCount),
                          style: AppTypography.tabular(
                            theme.textTheme.titleMedium?.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          '≥ 14:00',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (hasSleepCompare) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: sleepTone.container.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.bedtime_rounded,
                          size: 16,
                          color: sleepTone.accent,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l10n.t('analytics_caff_sleep_compare'),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: sleepTone.onContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${l10n.t('analytics_caff_sleep_late')}: ${UnitConverter.formatSleepDuration(snapshot.avgSleepWithLateCaffeineMinutes!)} (${snapshot.lateCaffeineSleepDays}d)  ·  ${l10n.t('analytics_caff_sleep_other')}: ${UnitConverter.formatSleepDuration(snapshot.avgSleepWithoutLateCaffeineMinutes!)} (${snapshot.noLateCaffeineSleepDays}d)',
                      style: AppTypography.tabular(
                        theme.textTheme.bodySmall?.copyWith(
                          color: sleepTone.onContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
          if (topTags.isNotEmpty) ...[
            if (hasCaffeine) const SizedBox(height: 16),
            Text(
              l10n.t('analytics_tags_top_title'),
              style: theme.textTheme.labelLarge?.copyWith(
                color: moodTone.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            for (final item in topTags) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(
                      BuiltInDayTag.iconForKey(item.tagKey),
                      size: 16,
                      color: moodTone.accent,
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 112,
                      child: Text(
                        l10n.dayTagLabel(item.tagKey),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: (item.count / maxTagCount).clamp(0.0, 1.0),
                          minHeight: 7,
                          backgroundColor:
                              moodTone.container.withValues(alpha: 0.45),
                          valueColor: AlwaysStoppedAnimation(moodTone.accent),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${item.count}d',
                      style: AppTypography.tabular(
                        theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
