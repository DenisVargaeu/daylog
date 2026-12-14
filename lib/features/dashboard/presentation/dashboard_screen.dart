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
import '../../../shared/models/mood_level.dart';
import '../../../shared/models/user_preferences.dart';
import '../../../shared/widgets/daylog_logo.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/expressive_loading_screen.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../journal/data/journal_repository.dart';
import '../../journal/presentation/widgets/activity_editor_sheet.dart';
import '../../journal/presentation/widgets/food_picker_sheet.dart';
import '../../settings/data/preferences_repository.dart';
import '../../settings/presentation/theme_picker_widgets.dart';
import '../domain/dashboard_summary.dart';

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

            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
                  sliver: SliverList.list(
                    children: [
                      _ExpressiveHomeHeader(
                        now: now,
                        onTapLogo: () => context.push('/settings/about'),
                        onTapTheme: () => ThemeQuickPickerSheet.show(context),
                      ),
                      const SizedBox(height: 16),

                      // Expressive Today Hero Card
                      _TodayHeroCard(
                        todayRecord: summary.todayRecord,
                        activeHabitCount: activeHabitCount,
                        onOpenTodayJournal: () => context.go('/journal'),
                      ),
                      const SizedBox(height: 12),

                      // One-tap quick logging bar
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

                      // 1-tap mood check-in when mood hasn't been logged yet today
                      if (summary.todayRecord?.mood == null) ...[
                        const SizedBox(height: 12),
                        _QuickMoodCheckInCard(
                          onSelectMood: (mood) =>
                              _quickSetMood(context, ref, todayKey, mood),
                        ),
                      ],

                      // Today's 2x2 Bento Grid when logged
                      if (summary.todayRecord != null &&
                          summary.todayRecord!.hasAnyContent) ...[
                        const SizedBox(height: 14),
                        _TodayBentoGrid(
                          record: summary.todayRecord!,
                          prefs: prefs,
                          onOpenJournal: () => context.go('/journal'),
                        ),
                      ],

                      // Compact Currently Reading progress card when user tracks books
                      Builder(
                        builder: (context) {
                          final books =
                              ref.watch(activeBooksProvider).valueOrNull ??
                                  const <BookItem>[];
                          if (books.isEmpty) return const SizedBox.shrink();
                          final latestPages =
                              ref.watch(latestBookPagesProvider);
                          return Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: _CurrentlyReadingHomeCard(
                              books: books,
                              latestPageByBook: latestPages,
                              onOpenJournal: () => context.go('/journal'),
                              onOpenAnalytics: () => context.go('/analytics'),
                            ),
                          );
                        },
                      ),

                      // Interactive 7-day rhythm strip & highlights (when entries exist)
                      if (summary.totalEntriesCount > 0) ...[
                        const SizedBox(height: 16),
                        _WeeklyRhythmCard(
                          today: DaylogDateUtils.dateOnly(now),
                          recordsByKey: recordsByKey,
                          summary: summary,
                          onOpenDate: (dateKey) =>
                              context.push('/entry/$dateKey'),
                        ),
                        SectionHeader(
                          title: l10n.t('home_highlights'),
                          subtitle: l10n.t('home_highlights_sub'),
                        ),
                        _HighlightsGroup(
                          summary: summary,
                          onOpenDate: (dateKey) =>
                              context.push('/entry/$dateKey'),
                        ),
                      ],

                      SectionHeader(
                        title: l10n.t('home_recent_entries'),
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

class _ExpressiveHomeHeader extends StatelessWidget {
  const _ExpressiveHomeHeader({
    required this.now,
    required this.onTapLogo,
    required this.onTapTheme,
  });

  final DateTime now;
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
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    DaylogDateUtils.formatHeaderDate(
                      now,
                      locale: context.l10n.languageCode,
                    ),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.l10n.greetingForHour(now.hour),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            tooltip: context.l10n.t('theme_quick_title'),
            onPressed: onTapTheme,
            icon: const Icon(Icons.palette_outlined, size: 20),
          ),
          const SizedBox(width: 8),
          ExpressiveTapScale(
            onTap: onTapLogo,
            child: const DaylogLogo(size: 46, useThemeColors: true),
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

    return ExpressiveSurface(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressiveIconBadge(
                icon: Icons.mood_rounded,
                backgroundColor: moodTone.container,
                foregroundColor: moodTone.onContainer,
                size: 30,
                iconSize: 17,
                radius: 10,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.t('home_quick_mood_prompt'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w700,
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
                    color: mood.accentColor(scheme).withValues(alpha: 0.14),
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
      ),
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

    return ExpressiveSurface(
      radius: AppShapes.heroRadius + 2,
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
                      hasEntry
                          ? context.l10n.t('home_logged_today')
                          : context.l10n.t('home_no_entry_today'),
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
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: scheme.surface.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    todayRecord!.mood!.icon,
                    size: 24,
                    color: todayRecord!.mood!.accentColor(scheme),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            hasEntry
                ? context.l10n.t('home_hero_underway')
                : context.l10n.t('home_hero_check_in'),
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: hasEntry ? scheme.onPrimaryContainer : scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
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
              color: hasEntry
                  ? scheme.onPrimaryContainer.withValues(alpha: 0.86)
                  : scheme.onSurfaceVariant,
            ),
          ),
          if (hasEntry) ...[
            const SizedBox(height: 14),
            ExpressiveWavyProgress(
              value: progress,
              height: 10,
              activeColor: scheme.onPrimaryContainer,
              trackColor: scheme.onPrimaryContainer.withValues(alpha: 0.18),
            ),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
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
              label: Text(
                hasEntry
                    ? context.l10n.t('home_open_today_journal')
                    : context.l10n.t('home_start_today_log'),
              ),
            ),
          ),
        ],
      ),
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
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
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

class _TodayBentoGrid extends StatelessWidget {
  const _TodayBentoGrid({
    required this.record,
    required this.prefs,
    required this.onOpenJournal,
  });

  final DailyRecord record;
  final UserPreferences prefs;
  final VoidCallback onOpenJournal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final brightness = theme.brightness;
    final moodTone = SectionColors.mood(brightness);
    final sleepTone = SectionColors.sleep(brightness);
    final waterTone = SectionColors.hydration(brightness);
    final foodTone = SectionColors.food(brightness);
    final activityTone = SectionColors.activity(brightness);
    final energyText = record.foodLogs.isNotEmpty
        ? '~${record.totalFoodCalories} kcal'
        : (record.totalActivityMinutes > 0
            ? '~${record.totalActivityCalories} kcal'
            : l10n.t('common_not_logged'));
    final energySub = record.foodLogs.isNotEmpty && record.activities.isNotEmpty
        ? '~${record.totalActivityCalories} kcal ${l10n.t('energy_burned').toLowerCase()}'
        : (record.totalActivityMinutes > 0
            ? UnitConverter.formatActivityDuration(record.totalActivityMinutes)
            : l10n.t('journal_chapter_food_move'));

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _BentoTile(
                icon: record.mood?.icon ?? Icons.mood_outlined,
                label: l10n.t('home_bento_mood'),
                value: record.mood != null
                    ? l10n.moodLabel(record.mood!)
                    : l10n.t('common_not_logged'),
                subtitle: record.mood != null
                    ? l10n.t('home_logged_today')
                    : l10n.t('common_optional'),
                badgeBg: record.mood != null
                    ? record.mood!.accentColor(scheme).withValues(alpha: 0.16)
                    : moodTone.container,
                badgeFg:
                    record.mood?.accentColor(scheme) ?? moodTone.onContainer,
                onTap: onOpenJournal,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _BentoTile(
                icon: Icons.bedtime_rounded,
                label: l10n.t('home_bento_sleep'),
                value: record.sleepMinutes != null
                    ? UnitConverter.formatSleepDuration(record.sleepMinutes!)
                    : l10n.t('common_not_logged'),
                subtitle: record.sleepQuality != null
                    ? l10n.sleepQualityLabel(record.sleepQuality!)
                    : l10n.t('journal_sleep_duration'),
                badgeBg: sleepTone.container,
                badgeFg: sleepTone.onContainer,
                onTap: onOpenJournal,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _BentoTile(
                icon: Icons.water_drop_rounded,
                label: l10n.t('home_bento_water'),
                value: (record.hydrationMl != null && record.hydrationMl! > 0)
                    ? UnitConverter.formatHydration(
                        record.hydrationMl!,
                        prefs.hydrationUnit,
                      )
                    : l10n.t('common_not_logged'),
                subtitle: l10n.t('journal_section_hydration'),
                badgeBg: waterTone.container,
                badgeFg: waterTone.onContainer,
                onTap: onOpenJournal,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _BentoTile(
                icon: record.foodLogs.isNotEmpty
                    ? Icons.restaurant_rounded
                    : Icons.directions_walk_rounded,
                label: l10n.t('home_bento_energy'),
                value: energyText,
                subtitle: energySub,
                badgeBg: record.foodLogs.isNotEmpty
                    ? foodTone.container
                    : activityTone.container,
                badgeFg: record.foodLogs.isNotEmpty
                    ? foodTone.onContainer
                    : activityTone.onContainer,
                onTap: onOpenJournal,
              ),
            ),
          ],
        ),
      ],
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
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final VoidCallback onTap;
  final Color badgeBg;
  final Color badgeFg;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ExpressiveSurface(
      padding: const EdgeInsets.all(14),
      radius: 20,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressiveIconBadge(
                icon: icon,
                size: 32,
                iconSize: 17,
                radius: 10,
                backgroundColor: badgeBg,
                foregroundColor: badgeFg,
              ),
              const SizedBox(width: 8),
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
          const SizedBox(height: 10),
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
            subtitle,
            style: theme.textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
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

    return ExpressiveSurface(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const ExpressiveIconBadge(
                icon: Icons.date_range_rounded,
                size: 34,
                iconSize: 18,
                radius: 10,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.t('home_7day_rhythm'),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                    Text(
                      l10n.tf('home_7day_logged', {
                        'logged': summary.last7DaysLoggedCount,
                      }),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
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
      ),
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

    return Material(
      color: logged
          ? scheme.primaryContainer
          : (isToday
              ? scheme.surfaceContainerHighest
              : scheme.surfaceContainerHigh),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: isToday
            ? BorderSide(color: scheme.primary, width: 1.5)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: logged
                      ? scheme.onPrimaryContainer
                      : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${date.day}',
                style: AppTypography.tabular(
                  theme.textTheme.labelLarge?.copyWith(
                    color:
                        logged ? scheme.onPrimaryContainer : scheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: 6,
                height: 6,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: AppTypography.tabular(
                    theme.textTheme.titleSmall?.copyWith(
                      color: scheme.onSurface,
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
              const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
              const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          leading: ExpressiveIconBadge(icon: mood.icon),
          title: Text(
              '${l10n.t('home_recent_mood')} (30d): ${l10n.moodLabel(mood)}'),
          subtitle: Text(l10n.daysCount(summary.mood30dSampleCount)),
        ),
      );
    }

    items.add(
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
    final previewBooks = books.take(2).toList();

    return ExpressiveSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressiveIconBadge(
                icon: Icons.menu_book_rounded,
                backgroundColor: readingTone.container,
                foregroundColor: readingTone.onContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.t('reading_home_card_title'),
                  style: theme.textTheme.titleMedium,
                ),
              ),
              TextButton(
                onPressed: onOpenAnalytics,
                child: Text(l10n.t('nav_analytics')),
              ),
            ],
          ),
          const SizedBox(height: 12),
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
      ),
    );
  }
}
