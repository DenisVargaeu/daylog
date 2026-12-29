import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/section_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../shared/models/book_item.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/medication_item.dart';
import '../../../shared/models/mood_level.dart';
import '../../../shared/models/user_preferences.dart';
import '../../../shared/widgets/daily_target_rings.dart';
import '../../../shared/widgets/daylog_logo.dart';
import '../../../shared/widgets/daylog_motion_widgets.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/expressive_loading_screen.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../journal/data/journal_repository.dart';
import '../../journal/presentation/widgets/activity_editor_sheet.dart';
import '../../journal/presentation/widgets/food_picker_sheet.dart';
import '../../screen_time/data/screen_time_service.dart';
import '../../settings/data/preferences_repository.dart';
import '../../settings/presentation/daily_targets_sheet.dart';
import '../../settings/presentation/theme_picker_widgets.dart';
import '../../smart_log/presentation/smart_log_sheet.dart';
import '../../steps/data/step_counter_service.dart';
import '../domain/dashboard_summary.dart';
import 'customize_dashboard_sheet.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  Future<void> _quickSetMood(
    BuildContext context,
    WidgetRef ref,
    String todayKey,
    MoodLevel mood,
  ) async {
    HapticFeedback.lightImpact();
    await ref.read(journalRepositoryProvider).setMood(todayKey, mood);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.tf('home_mood_logged', {
                'mood': context.l10n.moodLabel(mood),
              }),
            ),
          ),
        );
    }
  }

  Future<void> _quickAddWater(
    BuildContext context,
    WidgetRef ref,
    String todayKey,
    UserPreferences prefs,
  ) async {
    HapticFeedback.lightImpact();
    final step = UnitConverter.quickHydrationStepMl(prefs.hydrationUnit);
    await ref.read(journalRepositoryProvider).addHydration(todayKey, step);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.tf('home_water_added', {
                'amount': UnitConverter.quickHydrationStepLabel(
                  prefs.hydrationUnit,
                ).replaceFirst('+', ''),
              }),
            ),
          ),
        );
    }
  }

  Future<void> _quickAddFood(
    BuildContext context,
    WidgetRef ref,
    String todayKey,
  ) async {
    final food = await FoodPickerSheet.show(context);
    if (food == null) return;
    await ref.read(journalRepositoryProvider).addFoodLog(todayKey, food);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.tf('home_food_logged', {
                'name': food.foodName,
                'kcal': food.totalCalories,
              }),
            ),
          ),
        );
    }
  }

  Future<void> _quickAddActivity(
    BuildContext context,
    WidgetRef ref,
    String todayKey,
  ) async {
    final activity = await ActivityEditorSheet.show(context);
    if (activity == null) return;
    await ref.read(journalRepositoryProvider).addActivity(todayKey, activity);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.tf('home_activity_logged', {
                'type': context.l10n.activityTypeLabel(activity.type),
                'duration': UnitConverter.formatActivityDuration(
                  activity.durationMinutes,
                ),
              }),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recordsAsync = ref.watch(allRecordsProvider);
    final habitsAsync = ref.watch(activeHabitsProvider);
    final prefs = ref.watch(userPreferencesProvider);
    final l10n = context.l10n;
    final now = DateTime.now();
    final todayKey = DaylogDateUtils.toDateKey(now);

    return Scaffold(
      body: SafeArea(
        child: recordsAsync.when(
          loading: () => ExpressiveLoadingView(label: l10n.t('home_loading')),
          error: (error, _) => Center(
            child: Padding(
              padding: AppSpacing.pagePadding,
              child: EmptyStateView(
                icon: Icons.error_outline_rounded,
                title: l10n.t('home_error_title'),
                message: l10n.tf('home_error_body', {'error': error}),
                actionLabel: l10n.t('common_retry'),
                onAction: () => ref.invalidate(allRecordsProvider),
              ),
            ),
          ),
          data: (records) {
            final summary = DashboardSummary.fromRecords(records, now: now);
            final activeHabitCount = habitsAsync.valueOrNull?.length ?? 0;
            final recordsByKey = {for (final r in records) r.dateKey: r};
            final stepStatus = ref.watch(stepCounterProvider);
            final stStatus = ref.watch(screenTimeProvider);
            final meds = ref.watch(activeMedicationsProvider).valueOrNull ??
                const <MedicationItem>[];
            final books = ref.watch(activeBooksProvider).valueOrNull ??
                const <BookItem>[];
            final latestPages = ref.watch(latestBookPagesProvider);

            final todaySteps = math.max(
              summary.todayRecord?.steps ?? 0,
              stepStatus.todaySteps,
            );
            final todayScreenTime = math.max(
              summary.todayRecord?.screenTimeMinutes ?? 0,
              stStatus.todayMinutes,
            );

            Widget? buildSectionWidget(DashboardSectionId section) {
              if (!prefs.isDashboardSectionVisible(section)) return null;

              switch (section) {
                case DashboardSectionId.todaySummary:
                  return _TodayHeroCard(
                    todayRecord: summary.todayRecord,
                    activeHabitCount: activeHabitCount,
                    onOpenTodayJournal: () => context.go('/journal'),
                  );

                case DashboardSectionId.quickActions:
                  return Column(
                    children: [
                      _QuickActionsRow(
                        waterLabel: UnitConverter.quickHydrationStepLabel(
                          prefs.hydrationUnit,
                        ),
                        onQuickWater: () =>
                            _quickAddWater(context, ref, todayKey, prefs),
                        onQuickFood: () =>
                            _quickAddFood(context, ref, todayKey),
                        onQuickActivity: () =>
                            _quickAddActivity(context, ref, todayKey),
                      ),
                      if (prefs.smartLogEnabled) ...[
                        const SizedBox(height: 10),
                        _SmartLogHomeBar(
                          onTap: () async {
                            final saved = await SmartLogSheet.show(
                              context,
                              dateKey: todayKey,
                            );
                            if (saved && context.mounted) {
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      context.l10n.t('smart_log_saved_msg'),
                                    ),
                                  ),
                                );
                            }
                          },
                        ),
                      ],
                    ],
                  );

                case DashboardSectionId.dailyRings:
                  if (!prefs.dailyTargetsEnabled) return null;
                  return DailyTargetsRingsSection(
                    title: l10n.t('targets_title'),
                    rings: buildDailyTargetRings(
                      context: context,
                      prefs: prefs,
                      hydrationMl: summary.todayRecord?.hydrationMl,
                      sleepMinutes: summary.todayRecord?.sleepMinutes,
                      activityMinutes: summary.todayRecord != null &&
                              summary.todayRecord!.activities.isNotEmpty
                          ? summary.todayRecord!.totalActivityMinutes
                          : null,
                    ),
                    onTap: () => context.go('/journal'),
                    onEditTargets: () => DailyTargetsSheet.show(context),
                  );

                case DashboardSectionId.quickMood:
                  if (summary.todayRecord?.mood != null) return null;
                  return _QuickMoodCheckInCard(
                    onSelectMood: (mood) =>
                        _quickSetMood(context, ref, todayKey, mood),
                  );

                case DashboardSectionId.todayStats:
                  if (prefs.dashboardStats.isEmpty) return null;
                  final hasTodayData = summary.todayRecord != null &&
                      summary.todayRecord!.hasAnyContent;
                  final hasExtraMetricData = (prefs.dashboardStats
                              .contains(DashboardStatId.steps) &&
                          todaySteps > 0) ||
                      (prefs.dashboardStats
                              .contains(DashboardStatId.screenTime) &&
                          todayScreenTime > 0) ||
                      (prefs.dashboardStats.contains(DashboardStatId.weight) &&
                          summary.latestWeightRecord != null);
                  if (!hasTodayData &&
                      !hasExtraMetricData &&
                      !prefs.isDashboardCustomized) {
                    return null;
                  }
                  return _TodayStatsGrid(
                    selectedStats: prefs.dashboardStats,
                    record: summary.todayRecord,
                    summary: summary,
                    prefs: prefs,
                    activeHabitCount: activeHabitCount,
                    todaySteps: todaySteps,
                    todayScreenTimeMinutes: todayScreenTime,
                    onOpenJournal: () => context.go('/journal'),
                    onOpenSteps: () => context.go('/more/steps'),
                    onOpenScreenTime: () => context.go('/more/screen-time'),
                  );

                case DashboardSectionId.steps:
                  if (todaySteps <= 0 && !stepStatus.isActivelyTracking) {
                    return null;
                  }
                  final activityTone = SectionColors.activity(
                    Theme.of(context).brightness,
                  );
                  final scheme = Theme.of(context).colorScheme;
                  final theme = Theme.of(context);
                  final progress = prefs.targetDailySteps > 0
                      ? (todaySteps / prefs.targetDailySteps).clamp(0.0, 1.0)
                      : 0.0;
                  return DaylogSpringPress(
                    onTap: () => context.go('/more/steps'),
                    child: ExpressiveSurface(
                      color: scheme.surfaceContainerLow,
                      showBorder: true,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          ExpressiveIconBadge(
                            icon: Icons.directions_walk_rounded,
                            backgroundColor: activityTone.container,
                            foregroundColor: activityTone.onContainer,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      l10n.t('steps_today_label'),
                                      style:
                                          theme.textTheme.labelLarge?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    DaylogAnimatedMetricText(
                                      text:
                                          '${UnitConverter.formatStepsCount(todaySteps)} / ${UnitConverter.formatStepsCount(prefs.targetDailySteps)}',
                                      style: AppTypography.tabular(
                                        theme.textTheme.labelLarge?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: activityTone.accent,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    minHeight: 7,
                                    backgroundColor: activityTone.container
                                        .withValues(alpha: 0.55),
                                    valueColor: AlwaysStoppedAnimation(
                                      activityTone.accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: scheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  );

                case DashboardSectionId.screenTime:
                  if (todayScreenTime <= 0 && !stStatus.isActivelyTracking) {
                    return null;
                  }
                  final stTone = SectionColors.sleep(
                    Theme.of(context).brightness,
                  );
                  final scheme = Theme.of(context).colorScheme;
                  final theme = Theme.of(context);
                  final progress = prefs.targetScreenTimeMinutes > 0
                      ? (todayScreenTime / prefs.targetScreenTimeMinutes)
                          .clamp(0.0, 1.0)
                      : 0.0;
                  return DaylogSpringPress(
                    onTap: () => context.go('/more/screen-time'),
                    child: ExpressiveSurface(
                      color: scheme.surfaceContainerLow,
                      showBorder: true,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          ExpressiveIconBadge(
                            icon: Icons.phone_android_rounded,
                            backgroundColor: stTone.container,
                            foregroundColor: stTone.onContainer,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      l10n.t('st_today_label'),
                                      style:
                                          theme.textTheme.labelLarge?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    DaylogAnimatedMetricText(
                                      text: todayScreenTime > 0
                                          ? UnitConverter.formatSleepDuration(
                                              todayScreenTime,
                                            )
                                          : '0m',
                                      style: AppTypography.tabular(
                                        theme.textTheme.labelLarge?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: stTone.accent,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    minHeight: 7,
                                    backgroundColor: stTone.container
                                        .withValues(alpha: 0.55),
                                    valueColor: AlwaysStoppedAnimation(
                                      stTone.accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: scheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  );

                case DashboardSectionId.medications:
                  final todayDay = DaylogDateUtils.dateOnly(now);
                  final scheduledToday = [
                    for (final m in meds)
                      if (m.isScheduledForDate(todayDay))
                        for (final t in m.scheduleTimes) (med: m, time: t),
                  ]..sort((a, b) {
                      final c = a.time.compareTo(b.time);
                      return c != 0 ? c : a.med.name.compareTo(b.med.name);
                    });
                  if (scheduledToday.isEmpty) return null;
                  final takenSlots = <String>{
                    for (final log in summary.todayRecord?.medicationLogs ??
                        const <MedicationLogItem>[])
                      log.slotKey,
                  };
                  return _TodayMedicationsHomeCard(
                    slots: scheduledToday,
                    takenSlots: takenSlots,
                    onToggle: (med, time) async {
                      HapticFeedback.lightImpact();
                      await ref
                          .read(journalRepositoryProvider)
                          .toggleMedicationDose(
                            todayKey,
                            med,
                            time,
                          );
                    },
                    onOpenMedications: () => context.go('/more/medications'),
                  );

                case DashboardSectionId.reading:
                  if (books.isEmpty) return null;
                  return _CurrentlyReadingHomeCard(
                    books: books,
                    latestPageByBook: latestPages,
                    onOpenJournal: () => context.go('/journal'),
                    onOpenAnalytics: () => context.go('/analytics'),
                  );

                case DashboardSectionId.weeklyRhythm:
                  if (summary.totalEntriesCount <= 0) return null;
                  return _WeeklyRhythmCard(
                    today: DaylogDateUtils.dateOnly(now),
                    recordsByKey: recordsByKey,
                    summary: summary,
                    onOpenDate: (dateKey) => context.push('/entry/$dateKey'),
                  );

                case DashboardSectionId.highlights:
                  if (summary.totalEntriesCount <= 0) return null;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionHeader(
                        title: l10n.t('home_highlights'),
                        subtitle: l10n.t('home_highlights_sub'),
                        padding: const EdgeInsets.only(bottom: 6),
                      ),
                      _HighlightsGroup(
                        summary: summary,
                        onOpenDate: (dateKey) =>
                            context.push('/entry/$dateKey'),
                      ),
                    ],
                  );

                case DashboardSectionId.recentEntries:
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionHeader(
                        title: l10n.t('home_recent_entries'),
                        padding: const EdgeInsets.only(bottom: 8),
                        trailing: summary.recentRecords.isNotEmpty
                            ? TextButton(
                                onPressed: () => context.go('/history'),
                                child: Text(l10n.t('common_see_all')),
                              )
                            : null,
                      ),
                      if (summary.recentRecords.isEmpty)
                        EmptyStateView(
                          icon: Icons.auto_stories_outlined,
                          title: l10n.t('home_empty_title'),
                          message: l10n.t('home_empty_body'),
                          actionLabel: l10n.t('home_create_first_entry'),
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
                  );
              }
            }

            final renderedSections = <(DashboardSectionId, Widget)>[];
            for (final section in prefs.dashboardSectionOrder) {
              final widget = buildSectionWidget(section);
              if (widget != null) {
                renderedSections.add((section, widget));
              }
            }

            final children = <Widget>[
              DaylogStaggeredReveal(
                index: 0,
                child: _ExpressiveHomeHeader(
                  now: now,
                  userName: prefs.trimmedUserName,
                  onTapCustomize: () => CustomizeDashboardSheet.show(context),
                  onTapLogo: () => context.push('/settings/about'),
                  onTapTheme: () => ThemeQuickPickerSheet.show(context),
                ),
              ),
            ];

            if (renderedSections.isEmpty) {
              children.add(const FlatSectionDivider(height: 24));
              children.add(
                EmptyStateView(
                  icon: Icons.dashboard_customize_outlined,
                  title: l10n.t('dashboard_all_hidden_title'),
                  message: l10n.t('dashboard_all_hidden_body'),
                  actionLabel: l10n.t('dashboard_customize_action'),
                  onAction: () => CustomizeDashboardSheet.show(context),
                  compact: true,
                ),
              );
            } else {
              for (var i = 0; i < renderedSections.length; i++) {
                final (section, widget) = renderedSections[i];
                final prevSection = i > 0 ? renderedSections[i - 1].$1 : null;
                if (i == 0) {
                  children.add(const FlatSectionDivider(height: 24));
                } else if (prevSection == DashboardSectionId.todaySummary &&
                    section == DashboardSectionId.quickActions) {
                  children.add(const SizedBox(height: 16));
                } else {
                  children.add(const FlatSectionDivider(height: 26));
                }
                children.add(
                  DaylogStaggeredReveal(
                    index: math.min(i + 1, 5),
                    child: widget,
                  ),
                );
              }

              // Subtle bottom Customize Dashboard pill
              children.add(const SizedBox(height: 24));
              children.add(
                Center(
                  child: OutlinedButton.icon(
                    onPressed: () => CustomizeDashboardSheet.show(context),
                    icon: const Icon(
                      Icons.dashboard_customize_outlined,
                      size: 18,
                    ),
                    label: Text(l10n.t('dashboard_customize_action')),
                  ),
                ),
              );
            }

            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 36),
                  sliver: SliverList.list(children: children),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ExpressiveHomeHeader extends StatelessWidget {
  const _ExpressiveHomeHeader({
    required this.now,
    this.userName,
    required this.onTapCustomize,
    required this.onTapLogo,
    required this.onTapTheme,
  });

  final DateTime now;
  final String? userName;
  final VoidCallback onTapCustomize;
  final VoidCallback onTapLogo;
  final VoidCallback onTapTheme;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DaylogDateUtils.formatHeaderDate(
                    now,
                    locale: context.l10n.languageCode,
                  ),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  userName != null
                      ? '${context.l10n.greetingForHour(now.hour)}, $userName'
                      : context.l10n.greetingForHour(now.hour),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: context.l10n.t('dashboard_customize_title'),
            onPressed: onTapCustomize,
            icon: Icon(
              Icons.dashboard_customize_outlined,
              size: 22,
              color: scheme.onSurfaceVariant,
            ),
          ),
          IconButton(
            tooltip: context.l10n.t('theme_quick_title'),
            onPressed: onTapTheme,
            icon: Icon(
              Icons.palette_outlined,
              size: 22,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 4),
          ExpressiveTapScale(
            onTap: onTapLogo,
            child: const DaylogLogo(size: 38, useThemeColors: true),
          ),
        ],
      ),
    );
  }
}

class _QuickMoodCheckInCard extends StatelessWidget {
  const _QuickMoodCheckInCard({
    required this.onSelectMood,
  });

  final ValueChanged<MoodLevel> onSelectMood;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final moodTone = SectionColors.mood(theme.brightness);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.mood_rounded, size: 17, color: moodTone.accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.t('home_quick_mood_prompt'),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final mood in MoodLevel.values)
              Tooltip(
                message: l10n.moodLabel(mood),
                child: Material(
                  color: mood.accentColor(scheme).withValues(alpha: 0.13),
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onSelectMood(mood),
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Icon(
                        mood.icon,
                        size: 26,
                        color: mood.accentColor(scheme),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _TodayHeroCard extends StatelessWidget {
  const _TodayHeroCard({
    required this.todayRecord,
    required this.activeHabitCount,
    required this.onOpenTodayJournal,
  });

  final DailyRecord? todayRecord;
  final int activeHabitCount;
  final VoidCallback onOpenTodayJournal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasEntry = todayRecord != null && todayRecord!.hasAnyContent;
    final filledCount = todayRecord?.recordedFieldCount ?? 0;
    final progress = (filledCount / 6).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        hasEntry
                            ? Icons.check_circle_rounded
                            : Icons.edit_calendar_rounded,
                        size: 15,
                        color:
                            hasEntry ? scheme.primary : scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        hasEntry
                            ? context.l10n.t('home_logged_today')
                            : context.l10n.t('home_no_entry_today'),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: hasEntry
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hasEntry
                        ? context.l10n.t('home_hero_underway')
                        : context.l10n.t('home_hero_check_in'),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            if (todayRecord?.mood != null) ...[
              const SizedBox(width: 12),
              Icon(
                todayRecord!.mood!.icon,
                size: 28,
                color: todayRecord!.mood!.accentColor(scheme),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Text(
          hasEntry
              ? '${context.l10n.tf('home_hero_sections_logged', {
                      'count': filledCount,
                      'label': context.l10n.sectionsWord(filledCount),
                    })}${activeHabitCount > 0 && todayRecord!.completedHabitIds.isNotEmpty ? context.l10n.tf('home_hero_habits_progress', {
                      'done': todayRecord!.completedHabitIds.length,
                      'total': activeHabitCount,
                    }) : ''}.'
              : context.l10n.t('home_hero_empty_body'),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        if (hasEntry) ...[
          const SizedBox(height: 12),
          ExpressiveWavyProgress(
            value: progress,
            height: 8,
            activeColor: scheme.primary,
          ),
        ],
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: onOpenTodayJournal,
            icon: Icon(
              hasEntry ? Icons.edit_rounded : Icons.add_rounded,
              size: 18,
            ),
            label: Text(
              hasEntry
                  ? context.l10n.t('home_open_today_journal')
                  : context.l10n.t('home_start_today_log'),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow({
    required this.waterLabel,
    required this.onQuickWater,
    required this.onQuickFood,
    required this.onQuickActivity,
  });

  final String waterLabel;
  final VoidCallback onQuickWater;
  final VoidCallback onQuickFood;
  final VoidCallback onQuickActivity;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final waterTone = SectionColors.hydration(brightness);
    final foodTone = SectionColors.food(brightness);
    final activityTone = SectionColors.activity(brightness);
    return Row(
      children: [
        Expanded(
          child: _QuickActionChipTile(
            icon: Icons.water_drop_rounded,
            label: waterLabel,
            tint: waterTone.container,
            foreground: waterTone.onContainer,
            onTap: onQuickWater,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionChipTile(
            icon: Icons.restaurant_rounded,
            label: context.l10n.t('home_quick_food'),
            tint: foodTone.container,
            foreground: foodTone.onContainer,
            onTap: onQuickFood,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionChipTile(
            icon: Icons.directions_walk_rounded,
            label: context.l10n.t('home_quick_activity'),
            tint: activityTone.container,
            foreground: activityTone.onContainer,
            onTap: onQuickActivity,
          ),
        ),
      ],
    );
  }
}

class _SmartLogHomeBar extends StatelessWidget {
  const _SmartLogHomeBar({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;

    return DaylogSpringPress(
      onTap: onTap,
      child: Material(
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.35),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 18,
                color: scheme.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.t('smart_log_home_prompt'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                size: 17,
                color: scheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionChipTile extends StatelessWidget {
  const _QuickActionChipTile({
    required this.icon,
    required this.label,
    required this.tint,
    required this.foreground,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color tint;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExpressiveTapScale(
      onTap: onTap,
      child: Material(
        color: tint,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: foreground),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayStatsGrid extends StatelessWidget {
  const _TodayStatsGrid({
    required this.selectedStats,
    required this.record,
    required this.summary,
    required this.prefs,
    required this.activeHabitCount,
    required this.todaySteps,
    required this.todayScreenTimeMinutes,
    required this.onOpenJournal,
    required this.onOpenSteps,
    required this.onOpenScreenTime,
  });

  final List<DashboardStatId> selectedStats;
  final DailyRecord? record;
  final DashboardSummary summary;
  final UserPreferences prefs;
  final int activeHabitCount;
  final int todaySteps;
  final int todayScreenTimeMinutes;
  final VoidCallback onOpenJournal;
  final VoidCallback onOpenSteps;
  final VoidCallback onOpenScreenTime;

  _BentoTile _buildTile(
    BuildContext context,
    DashboardStatId stat,
    EdgeInsetsGeometry padding,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final brightness = theme.brightness;
    final rec = record;

    switch (stat) {
      case DashboardStatId.mood:
        final moodTone = SectionColors.mood(brightness);
        return _BentoTile(
          icon: rec?.mood?.icon ?? Icons.mood_outlined,
          label: l10n.t('home_bento_mood'),
          value: rec?.mood != null
              ? l10n.moodLabel(rec!.mood!)
              : l10n.t('common_not_logged'),
          subtitle: rec?.mood != null
              ? l10n.t('home_logged_today')
              : l10n.t('common_optional'),
          badgeBg: rec?.mood != null
              ? rec!.mood!.accentColor(scheme).withValues(alpha: 0.16)
              : moodTone.container,
          badgeFg: rec?.mood?.accentColor(scheme) ?? moodTone.accent,
          onTap: onOpenJournal,
          padding: padding,
        );

      case DashboardStatId.sleep:
        final sleepTone = SectionColors.sleep(brightness);
        return _BentoTile(
          icon: Icons.bedtime_rounded,
          label: l10n.t('home_bento_sleep'),
          value: rec?.sleepMinutes != null
              ? UnitConverter.formatSleepDuration(rec!.sleepMinutes!)
              : l10n.t('common_not_logged'),
          subtitle: rec?.sleepQuality != null
              ? l10n.sleepQualityLabel(rec!.sleepQuality!)
              : l10n.t('journal_sleep_duration'),
          badgeBg: sleepTone.container,
          badgeFg: sleepTone.accent,
          onTap: onOpenJournal,
          padding: padding,
        );

      case DashboardStatId.water:
        final waterTone = SectionColors.hydration(brightness);
        return _BentoTile(
          icon: Icons.water_drop_rounded,
          label: l10n.t('home_bento_water'),
          value: (rec?.hydrationMl != null && rec!.hydrationMl! > 0)
              ? UnitConverter.formatHydration(
                  rec.hydrationMl!,
                  prefs.hydrationUnit,
                )
              : l10n.t('common_not_logged'),
          subtitle:
              '${l10n.t('targets_goal_prefix')} ${UnitConverter.formatHydration(prefs.targetHydrationMl, prefs.hydrationUnit)}',
          badgeBg: waterTone.container,
          badgeFg: waterTone.accent,
          onTap: onOpenJournal,
          padding: padding,
        );

      case DashboardStatId.energy:
        final foodTone = SectionColors.food(brightness);
        final activityTone = SectionColors.activity(brightness);
        final hasFood = rec != null && rec.foodLogs.isNotEmpty;
        final hasAct = rec != null && rec.totalActivityMinutes > 0;
        final energyText = hasFood
            ? '~${rec.totalFoodCalories} kcal'
            : (hasAct
                ? '~${rec.totalActivityCalories} kcal'
                : l10n.t('common_not_logged'));
        final energySub = hasFood && rec.activities.isNotEmpty
            ? '~${rec.totalActivityCalories} kcal ${l10n.t('energy_burned').toLowerCase()}'
            : (hasAct
                ? UnitConverter.formatActivityDuration(rec.totalActivityMinutes)
                : l10n.t('journal_chapter_food_move'));
        return _BentoTile(
          icon: hasFood
              ? Icons.restaurant_rounded
              : Icons.directions_walk_rounded,
          label: l10n.t('home_bento_energy'),
          value: energyText,
          subtitle: energySub,
          badgeBg: hasFood ? foodTone.container : activityTone.container,
          badgeFg: hasFood ? foodTone.accent : activityTone.accent,
          onTap: onOpenJournal,
          padding: padding,
        );

      case DashboardStatId.activity:
        final activityTone = SectionColors.activity(brightness);
        final mins = rec?.totalActivityMinutes ?? 0;
        final actCount = rec?.activities.length ?? 0;
        return _BentoTile(
          icon: Icons.fitness_center_rounded,
          label: l10n.t('dashboard_stat_activity'),
          value: mins > 0
              ? UnitConverter.formatActivityDuration(mins)
              : l10n.t('common_not_logged'),
          subtitle: actCount > 0
              ? '~${rec!.totalActivityCalories} kcal'
              : '${l10n.t('targets_goal_prefix')} ${UnitConverter.formatActivityDuration(prefs.targetActivityMinutes)}',
          badgeBg: activityTone.container,
          badgeFg: activityTone.accent,
          onTap: onOpenJournal,
          padding: padding,
        );

      case DashboardStatId.habits:
        final habitsTone = SectionColors.habits(brightness);
        final done = rec?.completedHabitIds.length ?? 0;
        return _BentoTile(
          icon: Icons.task_alt_rounded,
          label: l10n.t('dashboard_stat_habits'),
          value: activeHabitCount > 0
              ? '$done / $activeHabitCount'
              : (done > 0 ? '$done' : l10n.t('common_not_logged')),
          subtitle:
              done > 0 ? l10n.habitsCount(done) : l10n.t('common_optional'),
          badgeBg: habitsTone.container,
          badgeFg: habitsTone.accent,
          onTap: onOpenJournal,
          padding: padding,
        );

      case DashboardStatId.weight:
        final bodyTone = SectionColors.body(brightness);
        final todayWeight = rec?.weightKg;
        final latest = summary.latestWeightRecord;
        final displayWeight = todayWeight ?? latest?.weightKg;
        final weightSub = todayWeight != null
            ? l10n.t('home_logged_today')
            : (latest != null
                ? l10n.tf('dashboard_stat_last_recorded', {
                    'date': DaylogDateUtils.formatFriendlyDate(
                      DaylogDateUtils.parseDateKey(latest.dateKey),
                      todayLabel: l10n.t('common_today'),
                      yesterdayLabel: l10n.t('common_yesterday'),
                      locale: l10n.languageCode,
                    ),
                  })
                : l10n.t('common_optional'));
        return _BentoTile(
          icon: Icons.monitor_weight_outlined,
          label: l10n.t('dashboard_stat_weight'),
          value: displayWeight != null
              ? UnitConverter.formatWeight(displayWeight, prefs.weightUnit)
              : l10n.t('common_not_logged'),
          subtitle: weightSub,
          badgeBg: bodyTone.container,
          badgeFg: bodyTone.accent,
          onTap: onOpenJournal,
          padding: padding,
        );

      case DashboardStatId.steps:
        final activityTone = SectionColors.activity(brightness);
        final pct = prefs.targetDailySteps > 0
            ? ((todaySteps / prefs.targetDailySteps) * 100).round()
            : 0;
        return _BentoTile(
          icon: Icons.directions_walk_rounded,
          label: l10n.t('dashboard_stat_steps'),
          value: todaySteps > 0
              ? UnitConverter.formatStepsCount(todaySteps)
              : l10n.t('common_not_logged'),
          subtitle: todaySteps > 0
              ? '$pct% · ${UnitConverter.formatStepsCount(prefs.targetDailySteps)}'
              : '${l10n.t('targets_goal_prefix')} ${UnitConverter.formatStepsCount(prefs.targetDailySteps)}',
          badgeBg: activityTone.container,
          badgeFg: activityTone.accent,
          onTap: onOpenSteps,
          padding: padding,
        );

      case DashboardStatId.screenTime:
        final stTone = SectionColors.sleep(brightness);
        return _BentoTile(
          icon: Icons.phone_android_rounded,
          label: l10n.t('dashboard_stat_screen_time'),
          value: todayScreenTimeMinutes > 0
              ? UnitConverter.formatSleepDuration(todayScreenTimeMinutes)
              : l10n.t('common_not_logged'),
          subtitle:
              '${l10n.t('targets_goal_prefix')} ${UnitConverter.formatSleepDuration(prefs.targetScreenTimeMinutes)}',
          badgeBg: stTone.container,
          badgeFg: stTone.accent,
          onTap: onOpenScreenTime,
          padding: padding,
        );

      case DashboardStatId.caffeine:
        final foodTone = SectionColors.food(brightness);
        final totalMg = rec?.totalCaffeineMg ?? 0;
        final latestCaff = rec?.latestCaffeineLog;
        return _BentoTile(
          icon: Icons.coffee_rounded,
          label: l10n.t('dashboard_stat_caffeine'),
          value: totalMg > 0 ? '~$totalMg mg' : l10n.t('common_not_logged'),
          subtitle: latestCaff != null
              ? '${rec!.caffeineLogs.length}× · ${latestCaff.timeOfDay}'
              : l10n.t('common_optional'),
          badgeBg: foodTone.container,
          badgeFg: foodTone.accent,
          onTap: onOpenJournal,
          padding: padding,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lineColor =
        Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.26);
    final rows = <Widget>[];
    final totalRows = (selectedStats.length + 1) ~/ 2;

    for (var rowIndex = 0; rowIndex < totalRows; rowIndex++) {
      final firstIndex = rowIndex * 2;
      final secondIndex = firstIndex + 1;
      final isFirstRow = rowIndex == 0;
      final isLastRow = rowIndex == totalRows - 1;
      final topPad = isFirstRow ? 4.0 : 14.0;
      final bottomPad = isLastRow ? 4.0 : 14.0;

      if (rowIndex > 0) {
        rows.add(Divider(height: 1, thickness: 1, color: lineColor));
      }

      if (secondIndex < selectedStats.length) {
        rows.add(
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _buildTile(
                    context,
                    selectedStats[firstIndex],
                    EdgeInsets.fromLTRB(0, topPad, 14, bottomPad),
                  ),
                ),
                VerticalDivider(width: 1, thickness: 1, color: lineColor),
                Expanded(
                  child: _buildTile(
                    context,
                    selectedStats[secondIndex],
                    EdgeInsets.fromLTRB(14, topPad, 0, bottomPad),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        rows.add(
          _buildTile(
            context,
            selectedStats[firstIndex],
            EdgeInsets.fromLTRB(0, topPad, 0, bottomPad),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

class _BentoTile extends StatelessWidget {
  const _BentoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.onTap,
    required this.badgeBg,
    required this.badgeFg,
    this.padding = const EdgeInsets.all(12),
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final VoidCallback onTap;
  final Color badgeBg;
  final Color badgeFg;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return DaylogSpringPress(
      onTap: onTap,
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: badgeFg),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            DaylogAnimatedMetricText(
              text: value,
              style: theme.textTheme.titleLarge?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklyRhythmCard extends StatelessWidget {
  const _WeeklyRhythmCard({
    required this.today,
    required this.recordsByKey,
    required this.summary,
    required this.onOpenDate,
  });

  final DateTime today;
  final Map<String, DailyRecord> recordsByKey;
  final DashboardSummary summary;
  final ValueChanged<String> onOpenDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final dayLetter = DateFormat('E', l10n.languageCode);
    final days = [
      for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.t('home_7day_rhythm'),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.35,
                ),
              ),
            ),
            Text(
              l10n.tf('home_7day_logged', {
                'logged': summary.last7DaysLoggedCount,
              }),
              style: AppTypography.tabular(
                theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (var i = 0; i < days.length; i++) ...[
              Expanded(
                child: _DayPill(
                  date: days[i],
                  label:
                      dayLetter.format(days[i]).substring(0, 1).toUpperCase(),
                  record: recordsByKey[DaylogDateUtils.toDateKey(days[i])],
                  isToday: i == days.length - 1,
                  onTap: () => onOpenDate(DaylogDateUtils.toDateKey(days[i])),
                ),
              ),
              if (i < days.length - 1) const SizedBox(width: 6),
            ],
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _OverviewMetric(
                icon: Icons.bedtime_rounded,
                iconColor: SectionColors.sleep(theme.brightness).accent,
                value: summary.last7DaysAvgSleepMinutes != null
                    ? UnitConverter.formatSleepDuration(
                        summary.last7DaysAvgSleepMinutes!,
                      )
                    : '—',
                label: summary.last7DaysSleepSampleCount > 0
                    ? '${l10n.t('home_avg_sleep')} (${summary.last7DaysSleepSampleCount}d)'
                    : l10n.t('home_avg_sleep'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _OverviewMetric(
                icon: Icons.directions_walk_rounded,
                iconColor: SectionColors.activity(theme.brightness).accent,
                value: summary.last7DaysTotalActivityMinutes > 0
                    ? UnitConverter.formatActivityDuration(
                        summary.last7DaysTotalActivityMinutes,
                      )
                    : '—',
                label: summary.last7DaysActiveDaysCount > 0
                    ? '${l10n.t('home_active_time')} (${summary.last7DaysActiveDaysCount}d)'
                    : l10n.t('home_active_time'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.date,
    required this.label,
    required this.record,
    required this.isToday,
    required this.onTap,
  });

  final DateTime date;
  final String label;
  final DailyRecord? record;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final logged = record != null;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          children: [
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: isToday ? scheme.primary : scheme.onSurfaceVariant,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: logged
                    ? scheme.primaryContainer
                    : (isToday
                        ? scheme.surfaceContainerHigh
                        : Colors.transparent),
                border: isToday && !logged
                    ? Border.all(color: scheme.primary, width: 1.5)
                    : null,
              ),
              child: Text(
                '${date.day}',
                style: AppTypography.tabular(
                  theme.textTheme.labelLarge?.copyWith(
                    color: logged
                        ? scheme.onPrimaryContainer
                        : (isToday ? scheme.primary : scheme.onSurface),
                    fontWeight:
                        logged || isToday ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: logged
                    ? (record!.mood?.accentColor(scheme) ?? scheme.primary)
                    : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverviewMetric extends StatelessWidget {
  const _OverviewMetric({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: AppTypography.tabular(
                    theme.textTheme.titleSmall?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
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
    final l10n = context.l10n;
    final items = <Widget>[];

    if (summary.longestSleepRecord != null) {
      final longest = summary.longestSleepRecord!;
      items.add(
        ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          leading: const ExpressiveIconBadge(icon: Icons.bedtime_rounded),
          title: Text(
            '${l10n.t('home_longest_sleep')}: ${UnitConverter.formatSleepDuration(longest.minutes)}',
          ),
          subtitle: Text(
            DaylogDateUtils.formatFriendlyDate(
              DaylogDateUtils.parseDateKey(longest.dateKey),
              todayLabel: l10n.t('common_today'),
              yesterdayLabel: l10n.t('common_yesterday'),
              locale: l10n.languageCode,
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
              const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          leading: ExpressiveIconBadge(icon: mood.icon),
          title: Text(
              '${l10n.t('home_recent_mood')} (30d): ${l10n.moodLabel(mood)}'),
          subtitle: Text(l10n.daysCount(summary.mood30dSampleCount)),
        ),
      );
    }

    items.add(
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        leading: const ExpressiveIconBadge(icon: Icons.calendar_month_rounded),
        title: Text(
          '${l10n.t('home_total_entries')}: ${l10n.entriesCount(summary.totalEntriesCount)}',
        ),
        subtitle: Text(
          summary.activeDays30d > 0
              ? '${l10n.t('home_active_time')} (30d): ${l10n.daysCount(summary.activeDays30d)}'
              : l10n.t('settings_offline_banner'),
        ),
      ),
    );

    return ExpressiveGroup(children: items);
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
    final brightness = theme.brightness;

    final chips = <(IconData, String, Color)>[
      if (record.sleepMinutes != null)
        (
          Icons.bedtime_rounded,
          UnitConverter.formatSleepDuration(record.sleepMinutes!),
          SectionColors.sleep(brightness).accent,
        ),
      if (record.totalActivityMinutes > 0)
        (
          Icons.directions_walk_rounded,
          UnitConverter.formatActivityDuration(record.totalActivityMinutes),
          SectionColors.activity(brightness).accent,
        ),
      if (record.foodLogs.isNotEmpty)
        (
          Icons.restaurant_rounded,
          '~${record.totalFoodCalories} kcal',
          SectionColors.food(brightness).accent,
        ),
      if (record.hydrationMl != null && record.hydrationMl! > 0)
        (
          Icons.water_drop_rounded,
          UnitConverter.formatHydration(
            record.hydrationMl!,
            prefs.hydrationUnit,
          ),
          SectionColors.hydration(brightness).accent,
        ),
      if (record.completedHabitIds.isNotEmpty)
        (
          Icons.task_alt_rounded,
          context.l10n.habitsCount(record.completedHabitIds.length),
          SectionColors.habits(brightness).accent,
        ),
    ];

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 12),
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
                          DaylogDateUtils.formatFriendlyDate(
                            record.date,
                            todayLabel: context.l10n.t('common_today'),
                            yesterdayLabel: context.l10n.t('common_yesterday'),
                            locale: context.l10n.languageCode,
                          ),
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
                            context.l10n.moodLabel(record.mood!),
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
                                color: chip.$3,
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

class _CurrentlyReadingHomeCard extends StatelessWidget {
  const _CurrentlyReadingHomeCard({
    required this.books,
    required this.latestPageByBook,
    required this.onOpenJournal,
    required this.onOpenAnalytics,
  });

  final List<BookItem> books;
  final Map<int, int> latestPageByBook;
  final VoidCallback onOpenJournal;
  final VoidCallback onOpenAnalytics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final readingTone = SectionColors.reading(theme.brightness);
    // Prioritize unfinished books so Home shows what the user is actively reading.
    final sortedBooks = List<BookItem>.from(books)
      ..sort((a, b) {
        final aDone =
            a.totalPages > 0 && (latestPageByBook[a.id] ?? 0) >= a.totalPages;
        final bDone =
            b.totalPages > 0 && (latestPageByBook[b.id] ?? 0) >= b.totalPages;
        if (aDone != bDone) return aDone ? 1 : -1;
        return 0;
      });
    final previewBooks = sortedBooks.take(2).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.menu_book_rounded, size: 18, color: readingTone.accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.t('reading_home_card_title'),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: readingTone.accent,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.35,
                ),
              ),
            ),
            TextButton(
              onPressed: onOpenAnalytics,
              child: Text(l10n.t('nav_analytics')),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < previewBooks.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          Builder(
            builder: (context) {
              final book = previewBooks[i];
              final page = latestPageByBook[book.id] ?? 0;
              final frac = book.totalPages <= 0
                  ? 0.0
                  : (page / book.totalPages).clamp(0.0, 1.0);
              final pct = (frac * 100).round();
              return InkWell(
                onTap: onOpenJournal,
                borderRadius: BorderRadius.circular(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            book.title,
                            style: theme.textTheme.titleSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'p. $page/${book.totalPages} · $pct%',
                          style: AppTypography.tabular(
                            theme.textTheme.labelMedium?.copyWith(
                              color: readingTone.accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ExpressiveWavyProgress(
                      value: frac,
                      height: 8,
                      activeColor: readingTone.accent,
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _TodayMedicationsHomeCard extends StatelessWidget {
  const _TodayMedicationsHomeCard({
    required this.slots,
    required this.takenSlots,
    required this.onToggle,
    required this.onOpenMedications,
  });

  final List<({MedicationItem med, String time})> slots;
  final Set<String> takenSlots;
  final Future<void> Function(MedicationItem med, String time) onToggle;
  final VoidCallback onOpenMedications;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tone = SectionColors.medications(theme.brightness);
    final doneCount =
        slots.where((s) => takenSlots.contains('${s.med.id}@${s.time}')).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            ExpressiveIconBadge(
              icon: Icons.medication_rounded,
              backgroundColor: tone.container,
              foregroundColor: tone.onContainer,
              size: 32,
              iconSize: 17,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.t('med_title'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    l10n.tf('med_today_progress', {
                      'done': doneCount,
                      'total': slots.length,
                    }),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: tone.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: onOpenMedications,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              child: Text(l10n.t('common_see_all')),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final slot in slots.take(6))
              Builder(
                builder: (context) {
                  final taken =
                      takenSlots.contains('${slot.med.id}@${slot.time}');
                  return FilterChip(
                    selected: taken,
                    showCheckmark: true,
                    selectedColor: tone.container,
                    checkmarkColor: tone.onContainer,
                    backgroundColor: scheme.surfaceContainerLow,
                    label: Text(
                      '${slot.time} · ${slot.med.name}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: taken ? tone.onContainer : scheme.onSurface,
                        fontWeight: taken ? FontWeight.w700 : FontWeight.w500,
                        decoration: taken ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    onSelected: (_) => onToggle(slot.med, slot.time),
                  );
                },
              ),
          ],
        ),
      ],
    );
  }
}
