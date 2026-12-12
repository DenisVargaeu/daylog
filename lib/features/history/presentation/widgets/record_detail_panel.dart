import 'package:flutter/material.dart';

import '../../../../core/theme/app_shapes.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/section_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/unit_converter.dart';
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

    if (record == null) {
      return EmptyStateView(
        icon: Icons.event_note_outlined,
        title: DaylogDateUtils.formatFriendlyDate(date),
        message: 'No journal entry recorded for this day.',
        actionLabel: 'Log this day',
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
      padding: const EdgeInsets.all(20),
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
                      DaylogDateUtils.formatFriendlyDate(r.date),
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${r.recordedFieldCount} ${r.recordedFieldCount == 1 ? 'section' : 'sections'} logged',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onDelete,
                tooltip: 'Delete entry',
                icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
              ),
              FilledButton.tonalIcon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: const Text('Edit'),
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
                  label: 'Mood: ${r.mood!.label}',
                  backgroundColor:
                      r.mood!.accentColor(scheme).withValues(alpha: 0.14),
                  foregroundColor: r.mood!.accentColor(scheme),
                ),
              if (r.sleepMinutes != null)
                MetricPill(
                  icon: Icons.bedtime_rounded,
                  label: r.sleepQuality != null
                      ? '${UnitConverter.formatSleepDuration(r.sleepMinutes!)} · ${r.sleepQuality!.label}'
                      : 'Sleep ${UnitConverter.formatSleepDuration(r.sleepMinutes!)}',
                  backgroundColor: sleepTone.container,
                  foregroundColor: sleepTone.onContainer,
                )
              else if (r.sleepQuality != null)
                MetricPill(
                  icon: r.sleepQuality!.icon,
                  label: 'Sleep: ${r.sleepQuality!.label}',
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
            ],
          ),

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
            Text('Food & snacks', style: theme.textTheme.titleSmall),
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
            Text('Physical activity', style: theme.textTheme.titleSmall),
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
                            activity.type.label,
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
                                activity.intensity!.label,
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
            Text('Habits completed', style: theme.textTheme.titleSmall),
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
            Text('Notes', style: theme.textTheme.titleSmall),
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
