import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/section_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../shared/models/activity_type.dart';
import '../../../shared/models/user_preferences.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/estimate_disclaimer_banner.dart';
import '../../../shared/widgets/expressive_loading_screen.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../../shared/widgets/metric_pill.dart';
import '../../journal/data/journal_repository.dart';
import '../../journal/presentation/widgets/activity_editor_sheet.dart';
import '../../journal/presentation/widgets/food_picker_sheet.dart';
import '../../settings/data/preferences_repository.dart';
import '../domain/activity_suggestion_engine.dart';

/// Material 3 Expressive tab displaying neutral, approximate physical activity
/// ideas based on today's logged food & snacks minus already-logged movement.
class SuggestionsScreen extends ConsumerStatefulWidget {
  const SuggestionsScreen({super.key});

  @override
  ConsumerState<SuggestionsScreen> createState() => _SuggestionsScreenState();
}

class _SuggestionsScreenState extends ConsumerState<SuggestionsScreen> {
  ActivityIntensity? _effortFilter;

  Future<void> _logFoodToday(String todayKey) async {
    final food = await FoodPickerSheet.show(context);
    if (food == null || !mounted) return;
    try {
      if (ref.read(currentDateKeyProvider) != todayKey) {
        ref.read(currentDateKeyProvider.notifier).state = todayKey;
      }
      await ref.read(journalRepositoryProvider).addFoodLog(todayKey, food);
      if (mounted) {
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
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _logSuggestedActivity(
    String todayKey,
    ActivitySuggestion suggestion,
  ) async {
    final activity = await ActivityEditorSheet.show(
      context,
      initial: suggestion.toActivityItem(),
    );
    if (activity == null || !mounted) return;
    try {
      if (ref.read(currentDateKeyProvider) != todayKey) {
        ref.read(currentDateKeyProvider.notifier).state = todayKey;
      }
      await ref.read(journalRepositoryProvider).addActivity(todayKey, activity);
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                context.l10n.tf('ideas_logged_snack', {
                  'type': context.l10n.activityTypeLabel(activity.type),
                  'duration': UnitConverter.formatActivityDuration(
                    activity.durationMinutes,
                  ),
                  'kcal': activity.effectiveCaloriesBurned,
                }),
              ),
            ),
          );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _openModeSheet(UserPreferences prefs) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (_) => const _SuggestionModeSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final todayKey = DaylogDateUtils.toDateKey(DaylogDateUtils.today());
    if (ref.read(currentDateKeyProvider) != todayKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (ref.read(currentDateKeyProvider) != todayKey) {
          ref.read(currentDateKeyProvider.notifier).state = todayKey;
        }
      });
    }
    final todayAsync = ref.watch(todayRecordProvider);
    final prefs = ref.watch(userPreferencesProvider);
    final latestWeight = ref.watch(latestWeightProvider);
    final effectiveWeightKg =
        prefs.useWeightForEstimates ? latestWeight?.weightKg : null;
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final foodTone = SectionColors.food(brightness);
    final activityTone = SectionColors.activity(brightness);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('ideas_title')),
        actions: [
          IconButton(
            onPressed: () => _openModeSheet(prefs),
            tooltip: l10n.t('ideas_mode_tooltip'),
            icon: const Icon(Icons.tune_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: todayAsync.when(
        loading: () => ExpressiveLoadingView(label: l10n.t('ideas_loading')),
        error: (e, _) => Center(
          child: Padding(
            padding: AppSpacing.pagePadding,
            child: EmptyStateView(
              icon: Icons.error_outline_rounded,
              title: l10n.t('ideas_error_title'),
              message: e.toString(),
              actionLabel: l10n.t('common_retry'),
              onAction: () => ref.invalidate(allRecordsProvider),
            ),
          ),
        ),
        data: (todayRecord) {
          final plan = ActivitySuggestionEngine.compute(
            todayRecord: todayRecord,
            mode: prefs.suggestionMode,
            extraMarginKcal: prefs.extraActivityMarginKcal,
            intensityFilter: _effortFilter,
            userWeightKg: effectiveWeightKg,
          );

          if (plan.isDisabled) {
            return Center(
              child: Padding(
                padding: AppSpacing.pagePadding,
                child: EmptyStateView(
                  icon: Icons.visibility_off_outlined,
                  title: l10n.t('ideas_off_title'),
                  message: l10n.t('ideas_off_body'),
                  actionLabel: l10n.t('ideas_enable'),
                  onAction: () => _openModeSheet(prefs),
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 36),
            children: [
              // Live energy & balance flat summary directly on canvas
              _SuggestionHeroCard(
                plan: plan,
                weightUnit: prefs.weightUnit,
                onTapMode: () => _openModeSheet(prefs),
                onQuickAddFood: () => _logFoodToday(todayKey),
              ),
              const SizedBox(height: 12),

              // Mandatory non-medical rough estimate disclaimer
              EstimateDisclaimerBanner(
                text: l10n.t('disclaimer_ideas'),
              ),
              const FlatSectionDivider(height: 24),

              if (!plan.hasFoodLogged)
                EmptyStateView(
                  icon: Icons.restaurant_outlined,
                  title: l10n.t('ideas_no_food_title'),
                  message: l10n.t('ideas_no_food_body'),
                  actionLabel: l10n.t('ideas_log_food_btn'),
                  onAction: () => _logFoodToday(todayKey),
                  compact: true,
                )
              else if (plan.isTargetMet)
                _BalancedTodayCard(
                  plan: plan,
                  onAddFood: () => _logFoodToday(todayKey),
                  onOpenJournal: () => context.go('/journal'),
                )
              else ...[
                // Effort filter chips
                SectionHeader(
                  title: l10n.t('ideas_movement_options'),
                  subtitle: l10n.t('ideas_movement_sub'),
                  padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
                ),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          selected: _effortFilter == null,
                          showCheckmark: false,
                          selectedColor: activityTone.container,
                          labelStyle: theme.textTheme.labelLarge?.copyWith(
                            color: _effortFilter == null
                                ? activityTone.onContainer
                                : scheme.onSurface,
                          ),
                          label: Text(l10n.t('ideas_recommended_pace')),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            setState(() => _effortFilter = null);
                          },
                        ),
                      ),
                      for (final effort in ActivityIntensity.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            selected: _effortFilter == effort,
                            showCheckmark: false,
                            selectedColor: activityTone.container,
                            labelStyle: theme.textTheme.labelLarge?.copyWith(
                              color: _effortFilter == effort
                                  ? activityTone.onContainer
                                  : scheme.onSurface,
                            ),
                            label: Text(l10n.activityIntensityLabel(effort)),
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setState(() => _effortFilter = effort);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Suggested activity flat hairline-divided list
                ExpressiveGroup(
                  children: [
                    for (final suggestion in plan.suggestions)
                      _ActivitySuggestionCard(
                        suggestion: suggestion,
                        onLog: () => _logSuggestedActivity(
                          todayKey,
                          suggestion,
                        ),
                      ),
                  ],
                ),
              ],

              // Transparent summary of today's food & logged activities
              if (todayRecord != null &&
                  (todayRecord.foodLogs.isNotEmpty ||
                      todayRecord.activities.isNotEmpty)) ...[
                const FlatSectionDivider(height: 28),
                SectionHeader(
                  title: l10n.t('ideas_todays_inputs'),
                  subtitle: l10n.t('ideas_todays_inputs_sub'),
                  padding: const EdgeInsets.only(bottom: 8),
                ),
                ExpressiveSurface(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (todayRecord.foodLogs.isNotEmpty) ...[
                        Text(
                          l10n.t('journal_section_food'),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: foodTone.accent,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final f in todayRecord.foodLogs)
                              MetricPill(
                                icon: Icons.restaurant_menu_rounded,
                                label:
                                    '${f.foodName} (${f.formattedServings}) · ~${f.totalCalories} kcal',
                                backgroundColor: foodTone.container,
                                foregroundColor: foodTone.onContainer,
                              ),
                          ],
                        ),
                      ],
                      if (todayRecord.foodLogs.isNotEmpty &&
                          todayRecord.activities.isNotEmpty)
                        const SizedBox(height: 14),
                      if (todayRecord.activities.isNotEmpty) ...[
                        Text(
                          l10n.t('ideas_already_logged'),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: activityTone.accent,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final a in todayRecord.activities)
                              MetricPill(
                                icon: a.type.icon,
                                label:
                                    '${l10n.activityTypeLabel(a.type)} ${UnitConverter.formatActivityDuration(a.durationMinutes)} · ~${a.effectiveCaloriesBurned} kcal',
                                backgroundColor: activityTone.container,
                                foregroundColor: activityTone.onContainer,
                              ),
                          ],
                        ),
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

class _SuggestionHeroCard extends StatelessWidget {
  const _SuggestionHeroCard({
    required this.plan,
    required this.weightUnit,
    required this.onTapMode,
    required this.onQuickAddFood,
  });

  final ActivitySuggestionPlan plan;
  final WeightUnit weightUnit;
  final VoidCallback onTapMode;
  final VoidCallback onQuickAddFood;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final foodTone = SectionColors.food(brightness);
    final activityTone = SectionColors.activity(brightness);

    final l10n = context.l10n;
    final modeBadgeText = plan.mode == ActivitySuggestionMode.extra
        ? l10n.tf('ideas_mode_badge_extra', {'kcal': plan.extraMarginKcal})
        : l10n.t('ideas_mode_badge_balance');

    return ExpressiveSurface(
      radius: AppShapes.heroRadius,
      color: plan.isTargetMet ? activityTone.container : null,
      showBorder: false,
      padding: plan.isTargetMet
          ? const EdgeInsets.all(18)
          : const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InkWell(
                onTap: onTapMode,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: plan.isTargetMet
                        ? activityTone.onContainer.withValues(alpha: 0.12)
                        : scheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 14,
                        color: plan.isTargetMet
                            ? activityTone.onContainer
                            : scheme.onSecondaryContainer,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        modeBadgeText,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: plan.isTargetMet
                              ? activityTone.onContainer
                              : scheme.onSecondaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: onQuickAddFood,
                icon: Icon(
                  Icons.add_rounded,
                  size: 18,
                  color: foodTone.accent,
                ),
                label: Text(
                  l10n.t('journal_tab_food'),
                  style: TextStyle(color: foodTone.accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!plan.hasFoodLogged)
            Text(
              l10n.t('ideas_log_food_hero'),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            )
          else if (plan.isTargetMet)
            Text(
              l10n.t('ideas_balanced_hero'),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: activityTone.onContainer,
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.tf('ideas_left_to_offset', {'kcal': plan.remainingKcal}),
                  style: AppTypography.tabular(
                    theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  plan.burnedKcal > 0
                      ? l10n.tf('ideas_counted_burn', {'kcal': plan.burnedKcal})
                      : l10n
                          .tf('ideas_based_on_food', {'kcal': plan.intakeKcal}),
                  style: theme.textTheme.bodySmall,
                ),
                if (plan.appliedWeightKg != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    l10n.tf('weight_adjusted_badge', {
                      'weight': UnitConverter.formatWeight(
                        plan.appliedWeightKg!,
                        weightUnit,
                      ),
                    }),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: activityTone.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          if (plan.hasFoodLogged) ...[
            const SizedBox(height: 14),
            ExpressiveWavyProgress(
              value: plan.progress,
              height: 10,
              activeColor: plan.isTargetMet
                  ? activityTone.onContainer
                  : activityTone.accent,
              trackColor: plan.isTargetMet
                  ? activityTone.onContainer.withValues(alpha: 0.16)
                  : scheme.surfaceContainerHighest,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _HeroStatBox(
                    icon: Icons.restaurant_rounded,
                    label: l10n.t('ideas_food_logged_box'),
                    value: '~${plan.intakeKcal} kcal',
                    bg: foodTone.container.withValues(alpha: 0.72),
                    fg: foodTone.onContainer,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _HeroStatBox(
                    icon: Icons.directions_walk_rounded,
                    label: l10n.t('ideas_activity_logged_box'),
                    value: '~${plan.burnedKcal} kcal',
                    bg: activityTone.container.withValues(alpha: 0.78),
                    fg: activityTone.onContainer,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _HeroStatBox extends StatelessWidget {
  const _HeroStatBox({
    required this.icon,
    required this.label,
    required this.value,
    required this.bg,
    required this.fg,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: fg.withValues(alpha: 0.85),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  value,
                  style: AppTypography.tabular(
                    theme.textTheme.titleSmall?.copyWith(color: fg),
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

class _ActivitySuggestionCard extends StatelessWidget {
  const _ActivitySuggestionCard({
    required this.suggestion,
    required this.onLog,
  });

  final ActivitySuggestion suggestion;
  final VoidCallback onLog;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final activityTone = SectionColors.activity(theme.brightness);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressiveIconBadge(
                icon: suggestion.type.icon,
                size: 38,
                iconSize: 20,
                radius: 12,
                backgroundColor: activityTone.container,
                foregroundColor: activityTone.onContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.activityTypeLabel(suggestion.type),
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      suggestion.tagline,
                      style: theme.textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  backgroundColor: activityTone.container,
                  foregroundColor: activityTone.onContainer,
                ),
                onPressed: onLog,
                child: Text(context.l10n.t('common_log')),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              MetricPill(
                icon: Icons.schedule_rounded,
                label:
                    '~${UnitConverter.formatActivityDuration(suggestion.durationMinutes)}',
                backgroundColor: activityTone.container.withValues(alpha: 0.6),
                foregroundColor: activityTone.onContainer,
              ),
              MetricPill(
                icon: Icons.speed_rounded,
                label: context.l10n.tf('ideas_effort_label', {
                  'effort':
                      context.l10n.activityIntensityLabel(suggestion.intensity),
                }),
              ),
              MetricPill(
                icon: Icons.local_fire_department_outlined,
                label: '~${suggestion.estimatedBurnKcal} kcal',
              ),
            ],
          ),
          if (suggestion.isLongSession) ...[
            const SizedBox(height: 10),
            Text(
              context.l10n.t('ideas_long_session'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BalancedTodayCard extends StatelessWidget {
  const _BalancedTodayCard({
    required this.plan,
    required this.onAddFood,
    required this.onOpenJournal,
  });

  final ActivitySuggestionPlan plan;
  final VoidCallback onAddFood;
  final VoidCallback onOpenJournal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activityTone = SectionColors.activity(theme.brightness);

    return ExpressiveSurface(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          ExpressiveIconBadge(
            icon: Icons.check_circle_outline_rounded,
            size: 52,
            iconSize: 28,
            radius: 16,
            backgroundColor: activityTone.container,
            foregroundColor: activityTone.onContainer,
          ),
          const SizedBox(height: 12),
          Text(
            context.l10n.t('ideas_balanced_title'),
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            context.l10n.tf('ideas_balanced_body', {
              'burned': plan.burnedKcal,
              'intake': plan.intakeKcal,
            }),
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: onAddFood,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(context.l10n.t('ideas_log_food_short')),
              ),
              FilledButton.tonalIcon(
                onPressed: onOpenJournal,
                icon: const Icon(Icons.edit_note_rounded, size: 18),
                label: Text(context.l10n.t('ideas_open_journal')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Quick bottom sheet to change Activity Ideas mode right from the tab.
class _SuggestionModeSheet extends ConsumerWidget {
  const _SuggestionModeSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(userPreferencesProvider);
    final notifier = ref.read(userPreferencesProvider.notifier);
    final theme = Theme.of(context);
    final activityTone = SectionColors.activity(theme.brightness);

    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.t('ideas_mode_sheet_title'),
              style: theme.textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            l10n.t('ideas_mode_sheet_body'),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ActivitySuggestionMode>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: ActivitySuggestionMode.balance,
                  label: Text(
                      l10n.suggestionModeLabel(ActivitySuggestionMode.balance)),
                ),
                ButtonSegment(
                  value: ActivitySuggestionMode.extra,
                  label: Text(
                      l10n.suggestionModeLabel(ActivitySuggestionMode.extra)),
                ),
                ButtonSegment(
                  value: ActivitySuggestionMode.off,
                  label: Text(
                      l10n.suggestionModeLabel(ActivitySuggestionMode.off)),
                ),
              ],
              selected: {prefs.suggestionMode},
              onSelectionChanged: (s) {
                final next = s.first;
                notifier.setSuggestionMode(next);
                if (next == ActivitySuggestionMode.off) {
                  Navigator.of(context).pop();
                }
              },
            ),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.suggestionModeDescription(prefs.suggestionMode),
            style: theme.textTheme.bodySmall,
          ),
          if (prefs.suggestionMode == ActivitySuggestionMode.extra) ...[
            const SizedBox(height: 16),
            Text(
              l10n.t('mode_extra_margin_label'),
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final margin in const [100, 200, 300])
                  ChoiceChip(
                    selected: prefs.extraActivityMarginKcal == margin,
                    showCheckmark: false,
                    selectedColor: activityTone.container,
                    labelStyle: theme.textTheme.labelLarge?.copyWith(
                      color: prefs.extraActivityMarginKcal == margin
                          ? activityTone.onContainer
                          : theme.colorScheme.onSurface,
                    ),
                    label: Text('-$margin kcal'),
                    onSelected: (_) =>
                        notifier.setExtraActivityMarginKcal(margin),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
