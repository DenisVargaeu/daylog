import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/section_colors.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/user_preferences.dart';
import '../../../shared/widgets/daylog_logo.dart';
import '../../../shared/widgets/estimate_disclaimer_banner.dart';
import '../../../shared/widgets/expressive_loading_screen.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../journal/data/journal_repository.dart';
import '../../settings/data/preferences_repository.dart';

/// Material 3 Expressive first-time setup guide allowing new users to
/// configure appearance, units, Activity Ideas mode, and starter habits.
///
/// Can also be replayed anytime from Settings (`isReplay: true`).
class SetupGuideScreen extends ConsumerStatefulWidget {
  const SetupGuideScreen({
    super.key,
    this.isReplay = false,
  });

  final bool isReplay;

  @override
  ConsumerState<SetupGuideScreen> createState() => _SetupGuideScreenState();
}

class _SetupGuideScreenState extends ConsumerState<SetupGuideScreen> {
  static const int _totalSteps = 4;

  late final PageController _pageController;
  int _currentStep = 0;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToStep(int step) {
    final target = step.clamp(0, _totalSteps - 1);
    HapticFeedback.selectionClick();
    _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _completeSetup() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    HapticFeedback.lightImpact();

    await ref.read(userPreferencesProvider.notifier).setHasCompletedSetup(true);

    if (!mounted) return;
    if (widget.isReplay && context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  Future<void> _promptAddHabit() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _QuickAddHabitDialog(),
    );
    if (name == null || name.trim().isEmpty) return;

    await ref.read(journalRepositoryProvider).createHabit(name: name.trim());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final prefs = ref.watch(userPreferencesProvider);
    final isLastStep = _currentStep == _totalSteps - 1;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                // Top progress & skip header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Step ${_currentStep + 1} of $_totalSteps',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: scheme.onSecondaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: _finishing ? null : _completeSetup,
                            child: Text(widget.isReplay ? 'Close' : 'Skip'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ExpressiveWavyProgress(
                        value: (_currentStep + 1) / _totalSteps,
                        height: 10,
                      ),
                    ],
                  ),
                ),

                // Step content pages
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (index) {
                      setState(() => _currentStep = index);
                    },
                    children: [
                      const _WelcomeStep(),
                      _LookAndUnitsStep(prefs: prefs),
                      _ActivityIdeasStep(prefs: prefs),
                      _StarterHabitsStep(onAddHabit: _promptAddHabit),
                    ],
                  ),
                ),

                // Bottom action bar
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    border: Border(
                      top: BorderSide(
                        color: scheme.outlineVariant.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      if (_currentStep > 0) ...[
                        OutlinedButton.icon(
                          onPressed: _finishing
                              ? null
                              : () => _goToStep(_currentStep - 1),
                          icon: const Icon(Icons.arrow_back_rounded, size: 18),
                          label: const Text('Back'),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _finishing
                              ? null
                              : isLastStep
                                  ? _completeSetup
                                  : () => _goToStep(_currentStep + 1),
                          icon: Icon(
                            isLastStep
                                ? Icons.check_rounded
                                : Icons.arrow_forward_rounded,
                            size: 20,
                          ),
                          label: Text(
                            isLastStep
                                ? (widget.isReplay
                                    ? 'Done'
                                    : 'Start journaling')
                                : 'Continue',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeStep extends StatelessWidget {
  const _WelcomeStep();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final hydrationTone = SectionColors.hydration(brightness);
    final activityTone = SectionColors.activity(brightness);
    final sleepTone = SectionColors.sleep(brightness);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: scheme.primaryContainer.withValues(alpha: 0.48),
            borderRadius: BorderRadius.circular(AppShapes.heroRadius),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DaylogLogo(size: 64, useThemeColors: false),
              const SizedBox(height: 18),
              Text(
                'Welcome to Daylog',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'A calm, offline-first daily health and lifestyle journal. Take 30 seconds to set your preferences — or skip and jump straight in.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ExpressiveGroup(
          children: [
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              leading: ExpressiveIconBadge(
                icon: Icons.shield_outlined,
                backgroundColor: hydrationTone.container,
                foregroundColor: hydrationTone.onContainer,
              ),
              title: const Text('100% offline & private'),
              subtitle: const Text(
                'Zero internet permission, zero accounts, and zero trackers. Everything lives locally in SQLite.',
              ),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              leading: ExpressiveIconBadge(
                icon: Icons.palette_outlined,
                backgroundColor: activityTone.container,
                foregroundColor: activityTone.onContainer,
              ),
              title: const Text('Every field is optional'),
              subtitle: const Text(
                'Log a quick glass of water, a snack, a workout, sleep, mood, habits, or notes — at your own pace.',
              ),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              leading: ExpressiveIconBadge(
                icon: Icons.insights_rounded,
                backgroundColor: sleepTone.container,
                foregroundColor: sleepTone.onContainer,
              ),
              title: const Text('Neutral & honest charts'),
              subtitle: const Text(
                'No body-shaming, no streak pressure, and missed days stay blank instead of dropping to zero.',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LookAndUnitsStep extends ConsumerWidget {
  const _LookAndUnitsStep({required this.prefs});

  final UserPreferences prefs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final notifier = ref.read(userPreferencesProvider.notifier);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Text(
          'Make it yours',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Choose your preferred theme and measurement units. Everything updates live and can be changed anytime in Settings.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SectionHeader(title: 'Appearance'),
        ExpressiveGroup(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Theme', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: Icon(Icons.brightness_auto_rounded, size: 18),
                          label: Text('System'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode_rounded, size: 18),
                          label: Text('Light'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode_rounded, size: 18),
                          label: Text('Dark'),
                        ),
                      ],
                      selected: {prefs.themeMode},
                      onSelectionChanged: (s) {
                        HapticFeedback.selectionClick();
                        notifier.setThemeMode(s.first);
                      },
                    ),
                  ),
                ],
              ),
            ),
            SwitchListTile(
              secondary: const ExpressiveIconBadge(
                icon: Icons.color_lens_outlined,
              ),
              title: const Text('Dynamic color'),
              subtitle: const Text(
                'Adapt palette to your Android Monet wallpaper',
              ),
              value: prefs.useDynamicColor,
              onChanged: (value) {
                HapticFeedback.selectionClick();
                notifier.setUseDynamicColor(value);
              },
            ),
          ],
        ),
        const SectionHeader(title: 'Units'),
        ExpressiveGroup(
          children: [
            _SetupUnitRow<WeightUnit>(
              icon: Icons.monitor_weight_outlined,
              title: 'Weight',
              value: prefs.weightUnit,
              options: const [
                (WeightUnit.kg, 'kg'),
                (WeightUnit.lb, 'lb'),
              ],
              onChanged: (u) {
                HapticFeedback.selectionClick();
                notifier.setWeightUnit(u);
              },
            ),
            _SetupUnitRow<HeightUnit>(
              icon: Icons.height_rounded,
              title: 'Height',
              value: prefs.heightUnit,
              options: const [
                (HeightUnit.cm, 'cm'),
                (HeightUnit.ftIn, 'ft/in'),
              ],
              onChanged: (u) {
                HapticFeedback.selectionClick();
                notifier.setHeightUnit(u);
              },
            ),
            _SetupUnitRow<HydrationUnit>(
              icon: Icons.water_drop_outlined,
              title: 'Hydration',
              value: prefs.hydrationUnit,
              options: const [
                (HydrationUnit.ml, 'ml / L'),
                (HydrationUnit.flOz, 'fl oz'),
              ],
              onChanged: (u) {
                HapticFeedback.selectionClick();
                notifier.setHydrationUnit(u);
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _ActivityIdeasStep extends ConsumerWidget {
  const _ActivityIdeasStep({required this.prefs});

  final UserPreferences prefs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final activityTone = SectionColors.activity(brightness);
    final foodTone = SectionColors.food(brightness);
    final notifier = ref.read(userPreferencesProvider.notifier);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Text(
          'Activity ideas',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'When you log foods or snacks, Daylog can show optional movement suggestions (sport, effort, and duration) in the Ideas tab — subtracting any sports you already logged.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 18),
        _ModeOptionCard(
          icon: Icons.balance_rounded,
          title: ActivitySuggestionMode.balance.label,
          subtitle: ActivitySuggestionMode.balance.description,
          selected: prefs.suggestionMode == ActivitySuggestionMode.balance,
          accentColor: activityTone.accent,
          containerColor: activityTone.container,
          onContainerColor: activityTone.onContainer,
          onTap: () {
            HapticFeedback.selectionClick();
            notifier.setSuggestionMode(ActivitySuggestionMode.balance);
          },
        ),
        const SizedBox(height: 10),
        _ModeOptionCard(
          icon: Icons.bolt_rounded,
          title: ActivitySuggestionMode.extra.label,
          subtitle: ActivitySuggestionMode.extra.description,
          selected: prefs.suggestionMode == ActivitySuggestionMode.extra,
          accentColor: foodTone.accent,
          containerColor: foodTone.container,
          onContainerColor: foodTone.onContainer,
          onTap: () {
            HapticFeedback.selectionClick();
            notifier.setSuggestionMode(ActivitySuggestionMode.extra);
          },
          footer: prefs.suggestionMode == ActivitySuggestionMode.extra
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final margin in const [100, 200, 300])
                        ChoiceChip(
                          label: Text('-$margin kcal'),
                          selected: prefs.extraActivityMarginKcal == margin,
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            notifier.setExtraActivityMarginKcal(margin);
                          },
                        ),
                    ],
                  ),
                )
              : null,
        ),
        const SizedBox(height: 10),
        _ModeOptionCard(
          icon: Icons.visibility_off_outlined,
          title: ActivitySuggestionMode.off.label,
          subtitle: ActivitySuggestionMode.off.description,
          selected: prefs.suggestionMode == ActivitySuggestionMode.off,
          accentColor: scheme.outline,
          containerColor: scheme.surfaceContainerHighest,
          onContainerColor: scheme.onSurface,
          onTap: () {
            HapticFeedback.selectionClick();
            notifier.setSuggestionMode(ActivitySuggestionMode.off);
          },
        ),
        const SizedBox(height: 16),
        const EstimateDisclaimerBanner(compact: true),
      ],
    );
  }
}

class _StarterHabitsStep extends ConsumerWidget {
  const _StarterHabitsStep({required this.onAddHabit});

  final VoidCallback onAddHabit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final habitsTone = SectionColors.habits(theme.brightness);
    final habitsAsync = ref.watch(allHabitsProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Text(
          'Pick your daily habits',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Toggle which starter habits appear in your Daily Journal, or add your own right now. You can edit or archive them anytime.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        habitsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: ExpressiveLoadingIndicator(size: 44)),
          ),
          error: (error, _) => Text(
            'Could not load habits right now.',
            style: theme.textTheme.bodyMedium?.copyWith(color: scheme.error),
          ),
          data: (habits) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (habits.isNotEmpty)
                  ExpressiveGroup(
                    children: [
                      for (final HabitDefinition habit in habits)
                        CheckboxListTile(
                          secondary: ExpressiveIconBadge(
                            icon: Icons.check_circle_outline_rounded,
                            backgroundColor: habit.isArchived
                                ? scheme.surfaceContainerHighest
                                : habitsTone.container,
                            foregroundColor: habit.isArchived
                                ? scheme.onSurfaceVariant
                                : habitsTone.onContainer,
                          ),
                          title: Text(habit.name),
                          subtitle: Text(
                            habit.isArchived
                                ? 'Hidden from daily checklist'
                                : 'Active in daily checklist',
                          ),
                          value: !habit.isArchived,
                          onChanged: (checked) {
                            HapticFeedback.selectionClick();
                            ref
                                .read(journalRepositoryProvider)
                                .setHabitArchived(habit.id, !(checked ?? true));
                          },
                        ),
                    ],
                  ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: onAddHabit,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add custom habit'),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppShapes.inputRadius),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.auto_awesome_outlined,
                size: 20,
                color: scheme.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'All set! You can replay this setup guide anytime from Settings.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ModeOptionCard extends StatelessWidget {
  const _ModeOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.accentColor,
    required this.containerColor,
    required this.onContainerColor,
    required this.onTap,
    this.footer,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final Color accentColor;
  final Color containerColor;
  final Color onContainerColor;
  final VoidCallback onTap;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: selected
          ? containerColor.withValues(alpha: 0.45)
          : scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AppShapes.containerRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppShapes.containerRadius),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppShapes.containerRadius),
            border: Border.all(
              width: selected ? 2 : 1,
              color: selected
                  ? accentColor
                  : scheme.outlineVariant.withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ExpressiveIconBadge(
                    icon: icon,
                    backgroundColor: containerColor,
                    foregroundColor: onContainerColor,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: selected ? accentColor : scheme.outline,
                  ),
                ],
              ),
              if (footer != null) footer!,
            ],
          ),
        ),
      ),
    );
  }
}

class _SetupUnitRow<T> extends StatelessWidget {
  const _SetupUnitRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          ExpressiveIconBadge(icon: icon),
          const SizedBox(width: 14),
          Expanded(
            child: Text(title, style: theme.textTheme.bodyLarge),
          ),
          SegmentedButton<T>(
            showSelectedIcon: false,
            segments: [
              for (final opt in options)
                ButtonSegment(value: opt.$1, label: Text(opt.$2)),
            ],
            selected: {value},
            onSelectionChanged: (s) => onChanged(s.first),
          ),
        ],
      ),
    );
  }
}

class _QuickAddHabitDialog extends StatefulWidget {
  const _QuickAddHabitDialog();

  @override
  State<_QuickAddHabitDialog> createState() => _QuickAddHabitDialogState();
}

class _QuickAddHabitDialogState extends State<_QuickAddHabitDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New daily habit'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        maxLength: 64,
        decoration: const InputDecoration(
          labelText: 'Habit name',
          hintText: 'e.g. Evening stretch',
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Add'),
        ),
      ],
    );
  }
}
