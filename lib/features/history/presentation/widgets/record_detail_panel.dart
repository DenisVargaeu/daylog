import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_shapes.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/section_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/unit_converter.dart';
import '../../../../shared/models/caffeine_and_tags.dart';
import '../../../../shared/models/daily_record.dart';
import '../../../../shared/models/user_preferences.dart';
import '../../../../shared/widgets/empty_state_view.dart';
import '../../../../shared/widgets/estimate_disclaimer_banner.dart';
import '../../../../shared/widgets/expressive_section.dart';
import '../../../../shared/widgets/metric_pill.dart';

/// Displays the full detail of a single day's journal record with edit/delete actions.
class RecordDetailPanel extends StatelessWidget {
  const RecordDetailPanel({
    super.key,
    required this.date,
    required this.record,
    required this.habitsById,
    required this.prefs,
    required this.onEdit,
    required this.onDelete,
  });

  final DateTime date;
  final DailyRecord? record;
  final Map<int, HabitDefinition> habitsById;
  final UserPreferences prefs;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;

    if (record == null) {
      return EmptyStateView(
        icon: Icons.event_note_outlined,
        title: DaylogDateUtils.formatFriendlyDate(
          date,
          todayLabel: l10n.t('common_today'),
          yesterdayLabel: l10n.t('common_yesterday'),
          locale: l10n.languageCode,
        ),
        message: l10n.t('history_no_entry_day'),
        actionLabel: l10n.t('history_add_entry_day'),
        onAction: onEdit,
        compact: true,
      );
    }

    final r = record!;
    final brightness = theme.brightness;
    final sleepTone = SectionColors.sleep(brightness);
    final waterTone = SectionColors.hydration(brightness);
    final foodTone = SectionColors.food(brightness);
    final activityTone = SectionColors.activity(brightness);
    final habitsTone = SectionColors.habits(brightness);
    final bodyTone = SectionColors.body(brightness);
    final completedHabits = r.completedHabitIds
        .map((id) => habitsById[id])
        .whereType<HabitDefinition>()
        .toList();

    return ExpressiveSurface(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DaylogDateUtils.formatFriendlyDate(
                        r.date,
                        todayLabel: l10n.t('common_today'),
                        yesterdayLabel: l10n.t('common_yesterday'),
                        locale: l10n.languageCode,
                      ),
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.tf('home_hero_sections_logged', {
                        'count': r.recordedFieldCount,
                        'label': l10n.sectionsWord(r.recordedFieldCount),
                      }),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onDelete,
                tooltip: l10n.t('journal_delete_entry'),
                icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
              ),
              FilledButton.tonalIcon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: Text(l10n.t('common_edit')),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Summary metric pills
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (r.mood != null)
                MetricPill(
                  icon: r.mood!.icon,
                  label:
                      '${l10n.t('home_bento_mood')}: ${l10n.moodLabel(r.mood!)}',
                  backgroundColor:
                      r.mood!.accentColor(scheme).withValues(alpha: 0.14),
                  foregroundColor: r.mood!.accentColor(scheme),
                ),
              if (r.sleepMinutes != null)
                MetricPill(
                  icon: Icons.bedtime_rounded,
                  label: r.sleepQuality != null
                      ? '${UnitConverter.formatSleepDuration(r.sleepMinutes!)} · ${l10n.sleepQualityLabel(r.sleepQuality!)}'
                      : '${l10n.t('home_bento_sleep')} ${UnitConverter.formatSleepDuration(r.sleepMinutes!)}',
                  backgroundColor: sleepTone.container,
                  foregroundColor: sleepTone.onContainer,
                )
              else if (r.sleepQuality != null)
                MetricPill(
                  icon: r.sleepQuality!.icon,
                  label:
                      '${l10n.t('home_bento_sleep')}: ${l10n.sleepQualityLabel(r.sleepQuality!)}',
                  backgroundColor: sleepTone.container,
                  foregroundColor: sleepTone.onContainer,
                ),
              if (r.hydrationMl != null && r.hydrationMl! > 0)
                MetricPill(
                  icon: Icons.water_drop_rounded,
                  label: UnitConverter.formatHydration(
                    r.hydrationMl!,
                    prefs.hydrationUnit,
                  ),
                  backgroundColor: waterTone.container,
                  foregroundColor: waterTone.onContainer,
                ),
              if (r.caffeineLogs.isNotEmpty)
                MetricPill(
                  icon: Icons.coffee_rounded,
                  label:
                      '~${r.totalCaffeineMg} mg (${r.caffeineLogs.length}× · ${r.latestCaffeineLog!.timeOfDay})',
                  backgroundColor: foodTone.container,
                  foregroundColor: foodTone.onContainer,
                ),
              for (final tag in r.dayTags)
                MetricPill(
                  icon: BuiltInDayTag.iconForKey(tag),
                  label: l10n.dayTagLabel(tag),
                  backgroundColor:
                      SectionColors.mood(theme.brightness).container,
                  foregroundColor:
                      SectionColors.mood(theme.brightness).onContainer,
                ),
              if (r.steps != null && r.steps! > 0)
                MetricPill(
                  icon: Icons.directions_walk_rounded,
                  label:
                      '${UnitConverter.formatStepsCount(r.steps!)} ${l10n.t('steps_unit')}',
                  backgroundColor: activityTone.container,
                  foregroundColor: activityTone.onContainer,
                ),
              if (r.screenTimeMinutes != null && r.screenTimeMinutes! > 0)
                MetricPill(
                  icon: Icons.phone_android_rounded,
                  label:
                      '${l10n.t('st_title')} ${UnitConverter.formatSleepDuration(r.screenTimeMinutes!)}',
                  backgroundColor: sleepTone.container,
                  foregroundColor: sleepTone.onContainer,
                ),
              if (r.weightKg != null)
                MetricPill(
                  icon: Icons.monitor_weight_outlined,
                  label: UnitConverter.formatWeight(
                    r.weightKg!,
                    prefs.weightUnit,
                  ),
                  backgroundColor: bodyTone.container,
                  foregroundColor: bodyTone.onContainer,
                ),
              if (r.heightCm != null)
                MetricPill(
                  icon: Icons.straighten_rounded,
                  label: UnitConverter.formatHeight(
                    r.heightCm!,
                    prefs.heightUnit,
                  ),
                  backgroundColor: bodyTone.container,
                  foregroundColor: bodyTone.onContainer,
                ),
              if (r.bmi != null)
                MetricPill(
                  icon: Icons.calculate_outlined,
                  label:
                      'BMI ${UnitConverter.formatBmi(r.bmi!)} · ${l10n.adultBmiCategoryLabel(UnitConverter.adultBmiCategory(r.bmi!))}',
                  backgroundColor: bodyTone.container,
                  foregroundColor: bodyTone.onContainer,
                ),
              for (final rl in r.readingLogs)
                MetricPill(
                  icon: Icons.menu_book_rounded,
                  label:
                      '${rl.bookTitle} · p. ${rl.pageNumber}/${rl.totalPages} (${rl.progressPercent}%)',
                  backgroundColor:
                      SectionColors.reading(theme.brightness).container,
                  foregroundColor:
                      SectionColors.reading(theme.brightness).onContainer,
                ),
            ],
          ),
          if (r.bmi != null) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 15,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.t('bmi_disclaimer'),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ],

          // Daily energy estimate summary (only when food or activity is logged)
          if (r.hasEnergyData) ...[
            const SizedBox(height: 16),
            DailyEnergyEstimateCard(
              intakeKcal: r.totalFoodCalories,
              burnedKcal: r.totalActivityCalories,
            ),
          ],

          // Food & snacks
          if (r.foodLogs.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(l10n.t('journal_section_food'),
                style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            for (final food in r.foodLogs)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    ExpressiveIconBadge(
                      icon: Icons.restaurant_menu_rounded,
                      size: 34,
                      iconSize: 17,
                      radius: 10,
                      backgroundColor: foodTone.container,
                      foregroundColor: foodTone.onContainer,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            food.foodName,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: scheme.onSurface,
                            ),
                          ),
                          Text(
                            [
                              '${food.formattedServings} ${food.servingLabel}',
                              if (food.note != null && food.note!.isNotEmpty)
                                food.note!,
                            ].join(' · '),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '~${food.totalCalories} kcal',
                      style: AppTypography.tabular(
                        theme.textTheme.labelLarge?.copyWith(
                          color: foodTone.accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],

          // Physical activities
          if (r.activities.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(l10n.t('journal_section_activity'),
                style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            for (final activity in r.activities)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    ExpressiveIconBadge(
                      icon: activity.type.icon,
                      size: 34,
                      iconSize: 17,
                      radius: 10,
                      backgroundColor: activityTone.container,
                      foregroundColor: activityTone.onContainer,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.activityTypeLabel(activity.type),
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: scheme.onSurface,
                            ),
                          ),
                          Text(
                            [
                              UnitConverter.formatActivityDuration(
                                activity.durationMinutes,
                              ),
                              if (activity.intensity != null)
                                l10n.activityIntensityLabel(
                                  activity.intensity!,
                                ),
                              if (activity.note != null &&
                                  activity.note!.isNotEmpty)
                                activity.note!,
                            ].join(' · '),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '~${activity.effectiveCaloriesBurned} kcal',
                      style: AppTypography.tabular(
                        theme.textTheme.labelLarge?.copyWith(
                          color: activityTone.accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],

          // Completed habits
          if (completedHabits.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(l10n.t('journal_section_habits'),
                style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final habit in completedHabits)
                  MetricPill(
                    icon: habit.icon,
                    label: habit.name,
                    backgroundColor: habitsTone.container,
                    foregroundColor: habitsTone.onContainer,
                  ),
              ],
            ),
          ],

          // Personal notes
          if (r.notes != null && r.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(l10n.t('journal_section_notes'),
                style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(AppShapes.inputRadius),
              ),
              child: Text(
                r.notes!.trim(),
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
