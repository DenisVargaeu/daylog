import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
    if (food == null) return;
    await ref.read(journalRepositoryProvider).addFoodLog(todayKey, food);
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Logged ${food.foodName} (~${food.totalCalories} kcal)',
            ),
          ),
        );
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
    if (activity == null) return;
    await ref.read(journalRepositoryProvider).addActivity(todayKey, activity);
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Logged ${activity.type.label} · ${UnitConverter.formatActivityDuration(activity.durationMinutes)} (~${activity.effectiveCaloriesBurned} kcal)',
            ),
          ),
        );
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
    final todayAsync = ref.watch(todayRecordProvider);
    final prefs = ref.watch(userPreferencesProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final foodTone = SectionColors.food(brightness);
    final activityTone = SectionColors.activity(brightness);
    final todayKey = DaylogDateUtils.toDateKey(DaylogDateUtils.today());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity ideas'),
        actions: [
          IconButton(
            onPressed: () => _openModeSheet(prefs),
            tooltip: 'Suggestion mode',
            icon: const Icon(Icons.tune_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: todayAsync.when(
        loading: () =>
            const ExpressiveLoadingView(label: 'Calculating movement ideas...'),
        error: (e, _) => Center(
          child: Padding(
            padding: AppSpacing.pagePadding,
            child: EmptyStateView(
              icon: Icons.error_outline_rounded,
              title: 'Unable to load today\'s log',
              message: e.toString(),
              actionLabel: 'Retry',
              onAction: () => ref.invalidate(todayRecordProvider),
            ),
          ),
        ),
        data: (todayRecord) {
          final plan = ActivitySuggestionEngine.compute(
            todayRecord: todayRecord,
            mode: prefs.suggestionMode,
            extraMarginKcal: prefs.extraActivityMarginKcal,
            intensityFilter: _effortFilter,
          );

          if (plan.isDisabled) {
            return Center(
              child: Padding(
                padding: AppSpacing.pagePadding,
                child: EmptyStateView(
                  icon: Icons.visibility_off_outlined,
                  title: 'Activity ideas are off',
                  message:
                      'You turned off movement suggestions in Settings. You can re-enable Balance or Extra active mode anytime.',
                  actionLabel: 'Enable ideas',
                  onAction: () => _openModeSheet(prefs),
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
            children: [
              // Live energy & balance hero card
              _SuggestionHeroCard(
                plan: plan,
                onTapMode: () => _openModeSheet(prefs),
                onQuickAddFood: () => _logFoodToday(todayKey),
              ),
              const SizedBox(height: 12),

              // Mandatory non-medical rough estimate disclaimer
              const EstimateDisclaimerBanner(
                text:
                    'Not medical, fitness, or nutritional advice. Calorie intake, burn rates, and activity durations are rough approximations only and are never exact. Your body also naturally uses energy at rest — listen to your body and rest whenever needed.',
              ),
              const SizedBox(height: 14),

              if (!plan.hasFoodLogged)
                EmptyStateView(
                  icon: Icons.restaurant_outlined,
                  title: 'No food or snacks logged today',
                  message:
                      'Log a snack or meal first to see approximate activity types, effort levels, and durations to roughly balance it out.',
                  actionLabel: 'Log food or snack',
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
                const SectionHeader(
                  title: 'Movement options',
                  subtitle:
                      'Pick an effort level or tap Log on any option below',
                  padding: EdgeInsets.fromLTRB(4, 4, 4, 10),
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
                          label: const Text('Recommended pace'),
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
                            label: Text(effort.label),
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

                // Suggested activity cards
                for (var i = 0; i < plan.suggestions.length; i++) ...[
                  _ActivitySuggestionCard(
                    suggestion: plan.suggestions[i],
                    onLog: () => _logSuggestedActivity(
                      todayKey,
                      plan.suggestions[i],
                    ),
                  ),
                  if (i < plan.suggestions.length - 1)
                    const SizedBox(height: 10),
                ],
              ],

              // Transparent summary of today's food & logged activities
              if (todayRecord != null &&
                  (todayRecord.foodLogs.isNotEmpty ||
                      todayRecord.activities.isNotEmpty)) ...[
                const SectionHeader(
                  title: 'Today\'s inputs',
                  subtitle: 'What these rough estimates are based on',
                ),
                ExpressiveSurface(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (todayRecord.foodLogs.isNotEmpty) ...[
                        Text(
                          'Food & snacks',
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
                          'Activities already logged',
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
                                    '${a.type.label} ${UnitConverter.formatActivityDuration(a.durationMinutes)} · ~${a.effectiveCaloriesBurned} kcal',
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
    required this.onTapMode,
    required this.onQuickAddFood,
  });

  final ActivitySuggestionPlan plan;
  final VoidCallback onTapMode;
  final VoidCallback onQuickAddFood;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final foodTone = SectionColors.food(brightness);
    final activityTone = SectionColors.activity(brightness);

    final modeBadgeText = plan.mode == ActivitySuggestionMode.extra
        ? 'Extra active (-${plan.extraMarginKcal} kcal)'
        : 'Balance (~0 net)';

    return ExpressiveSurface(
      radius: AppShapes.heroRadius,
      color: plan.isTargetMet
          ? activityTone.container
          : scheme.surfaceContainerLow,
      showBorder: !plan.isTargetMet,
      padding: const EdgeInsets.all(20),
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
                  'Food',
                  style: TextStyle(color: foodTone.accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!plan.hasFoodLogged)
            Text(
              'Log food to see ideas',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            )
          else if (plan.isTargetMet)
            Text(
              'Roughly balanced today',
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
                  '~${plan.remainingKcal} kcal left to offset',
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
                      ? 'Already counted ~${plan.burnedKcal} kcal from today\'s logged activity.'
                      : 'Based on ~${plan.intakeKcal} kcal logged in food & snacks today.',
                  style: theme.textTheme.bodySmall,
                ),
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
                    label: 'Food logged',
                    value: '~${plan.intakeKcal} kcal',
                    bg: foodTone.container.withValues(alpha: 0.72),
                    fg: foodTone.onContainer,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _HeroStatBox(
                    icon: Icons.directions_walk_rounded,
                    label: 'Activity logged',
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

    return ExpressiveSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressiveIconBadge(
                icon: suggestion.type.icon,
                size: 42,
                iconSize: 22,
                radius: 14,
                backgroundColor: activityTone.container,
                foregroundColor: activityTone.onContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      suggestion.type.label,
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
                child: const Text('Log'),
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
                label: '${suggestion.intensity.label} effort',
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
              'Longer rough equivalent — feel free to split across smaller sessions or mix activities.',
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
            'Today\'s logged movement meets your selected mode',
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Logged ~${plan.burnedKcal} kcal of activity against ~${plan.intakeKcal} kcal of logged food & snacks.',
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
                label: const Text('Log food'),
              ),
              FilledButton.tonalIcon(
                onPressed: onOpenJournal,
                icon: const Icon(Icons.edit_note_rounded, size: 18),
                label: const Text('Open journal'),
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

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Activity ideas mode', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            'Choose how rough movement suggestions compare to logged food & snacks, or turn them off.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ActivitySuggestionMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: ActivitySuggestionMode.balance,
                  label: Text('Balance'),
                ),
                ButtonSegment(
                  value: ActivitySuggestionMode.extra,
                  label: Text('Extra active'),
                ),
                ButtonSegment(
                  value: ActivitySuggestionMode.off,
                  label: Text('Off'),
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
            prefs.suggestionMode.description,
            style: theme.textTheme.bodySmall,
          ),
          if (prefs.suggestionMode == ActivitySuggestionMode.extra) ...[
            const SizedBox(height: 16),
            Text(
              'Extra activity margin beyond logged food',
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
