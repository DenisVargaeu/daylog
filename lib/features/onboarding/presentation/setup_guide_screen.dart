import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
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
import '../../settings/presentation/theme_picker_widgets.dart';

/// Material 3 Expressive first-time setup guide allowing new users to
/// choose language (default English, plus Slovak & German), appearance,
/// units, Activity Ideas mode, and starter habits.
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
    final l10n = context.l10n;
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
                              l10n.tf('setup_step_of', {
                                'current': _currentStep + 1,
                                'total': _totalSteps,
                              }),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: scheme.onSecondaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: _finishing ? null : _completeSetup,
                            child: Text(
                              widget.isReplay
                                  ? l10n.t('common_close')
                                  : l10n.t('common_skip'),
                            ),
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
                      _WelcomeAndLanguageStep(prefs: prefs),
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
                          label: Text(l10n.t('common_back')),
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
                                    ? l10n.t('common_done')
                                    : l10n.t('setup_start_journaling'))
                                : l10n.t('common_continue'),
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

class _WelcomeAndLanguageStep extends ConsumerWidget {
  const _WelcomeAndLanguageStep({required this.prefs});

  final UserPreferences prefs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final brightness = theme.brightness;
    final hydrationTone = SectionColors.hydration(brightness);
    final activityTone = SectionColors.activity(brightness);
    final sleepTone = SectionColors.sleep(brightness);
    final notifier = ref.read(userPreferencesProvider.notifier);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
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
              const DaylogLogo(size: 56, useThemeColors: false),
              const SizedBox(height: 14),
              Text(
                l10n.t('setup_welcome_title'),
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.t('setup_welcome_body'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        SectionHeader(
          title: l10n.t('setup_choose_language'),
          subtitle: l10n.t('setup_language_default_hint'),
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
        ),
        ExpressiveSurface(
          padding: const EdgeInsets.all(14),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<AppLanguage>(
              showSelectedIcon: false,
              segments: [
                for (final lang in AppLanguage.values)
                  ButtonSegment(
                    value: lang,
                    label: Text(lang.nativeName),
                  ),
              ],
              selected: {prefs.language},
              onSelectionChanged: (s) {
                HapticFeedback.selectionClick();
                notifier.setLanguage(s.first);
              },
            ),
          ),
        ),
        const SizedBox(height: 14),
        ExpressiveGroup(
          children: [
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              leading: ExpressiveIconBadge(
                icon: Icons.shield_outlined,
                backgroundColor: hydrationTone.container,
                foregroundColor: hydrationTone.onContainer,
              ),
              title: Text(l10n.t('setup_highlight_offline_title')),
              subtitle: Text(l10n.t('setup_highlight_offline_body')),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              leading: ExpressiveIconBadge(
                icon: Icons.palette_outlined,
                backgroundColor: activityTone.container,
                foregroundColor: activityTone.onContainer,
              ),
              title: Text(l10n.t('setup_highlight_optional_title')),
              subtitle: Text(l10n.t('setup_highlight_optional_body')),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              leading: ExpressiveIconBadge(
                icon: Icons.insights_rounded,
                backgroundColor: sleepTone.container,
                foregroundColor: sleepTone.onContainer,
              ),
              title: Text(l10n.t('setup_highlight_neutral_title')),
              subtitle: Text(l10n.t('setup_highlight_neutral_body')),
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
    final l10n = context.l10n;
    final notifier = ref.read(userPreferencesProvider.notifier);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Text(
          l10n.t('setup_look_title'),
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.t('setup_look_body'),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        SectionHeader(title: l10n.t('settings_section_appearance')),
        ExpressiveGroup(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.t('settings_theme'),
                      style: theme.textTheme.titleSmall),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: const Icon(Icons.brightness_auto_rounded,
                              size: 18),
                          label: Text(l10n.t('theme_system')),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          icon: const Icon(Icons.light_mode_rounded, size: 18),
                          label: Text(l10n.t('theme_light')),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          icon: const Icon(Icons.dark_mode_rounded, size: 18),
                          label: Text(l10n.t('theme_dark')),
                        ),
                      ],
                      selected: {prefs.themeMode},
                      onSelectionChanged: (s) {
                        HapticFeedback.selectionClick();
                        notifier.setThemeMode(s.first);
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.t('settings_color_palette'),
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  ThemePalettePicker(
                    selectedTheme: prefs.colorTheme,
                    isDynamicColorActive: prefs.useDynamicColor,
                    onSelectTheme: notifier.selectColorTheme,
                  ),
                ],
              ),
            ),
            SwitchListTile(
              secondary: const ExpressiveIconBadge(
                icon: Icons.color_lens_outlined,
              ),
              title: Text(l10n.t('settings_dynamic_color')),
              subtitle: Text(l10n.t('settings_dynamic_color_sub')),
              value: prefs.useDynamicColor,
              onChanged: (value) {
                HapticFeedback.selectionClick();
                notifier.setUseDynamicColor(value);
              },
            ),
          ],
        ),
        SectionHeader(title: l10n.t('settings_section_units')),
        ExpressiveGroup(
          children: [
            _SetupUnitRow<WeightUnit>(
              icon: Icons.monitor_weight_outlined,
              title: l10n.t('unit_weight'),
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
              title: l10n.t('unit_height'),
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
              title: l10n.t('unit_hydration'),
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
    final l10n = context.l10n;
    final brightness = theme.brightness;
    final activityTone = SectionColors.activity(brightness);
    final foodTone = SectionColors.food(brightness);
    final notifier = ref.read(userPreferencesProvider.notifier);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Text(
          l10n.t('setup_ideas_title'),
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.t('setup_ideas_body'),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 18),
        _ModeOptionCard(
          icon: Icons.balance_rounded,
          title: l10n.suggestionModeLabel(ActivitySuggestionMode.balance),
          subtitle:
              l10n.suggestionModeDescription(ActivitySuggestionMode.balance),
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
          title: l10n.suggestionModeLabel(ActivitySuggestionMode.extra),
          subtitle:
              l10n.suggestionModeDescription(ActivitySuggestionMode.extra),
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
          title: l10n.suggestionModeLabel(ActivitySuggestionMode.off),
          subtitle: l10n.suggestionModeDescription(ActivitySuggestionMode.off),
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
    final l10n = context.l10n;
    final habitsTone = SectionColors.habits(theme.brightness);
    final habitsAsync = ref.watch(allHabitsProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Text(
          l10n.t('setup_habits_title'),
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.t('setup_habits_body'),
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
            l10n.t('setup_habits_error'),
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
                                ? l10n.t('setup_habit_hidden')
                                : l10n.t('setup_habit_active'),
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
                  label: Text(l10n.t('setup_add_custom_habit')),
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
                  l10n.t('setup_all_set_note'),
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
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.t('setup_new_habit_dialog_title')),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        maxLength: 64,
        decoration: InputDecoration(
          labelText: l10n.t('setup_new_habit_label'),
          hintText: l10n.t('setup_new_habit_hint'),
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.t('common_cancel')),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(l10n.t('common_add')),
        ),
      ],
    );
  }
}
