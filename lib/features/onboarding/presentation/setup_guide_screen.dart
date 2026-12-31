import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/section_colors.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/user_preferences.dart';
import '../../../shared/widgets/daily_target_rings.dart';
import '../../../shared/widgets/daylog_logo.dart';
import '../../../shared/widgets/estimate_disclaimer_banner.dart';
import '../../../shared/widgets/expressive_loading_screen.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../journal/data/journal_repository.dart';
import '../../medications/data/medication_reminder_service.dart';
import '../../pulse/data/ble_heart_rate_service.dart';
import '../../pulse/data/pulse_camera_service.dart';
import '../../screen_time/data/screen_time_service.dart';
import '../../settings/data/preferences_repository.dart';
import '../../settings/presentation/theme_picker_widgets.dart';
import '../../steps/data/step_counter_service.dart';

/// Flagship Material 3 Expressive first-time setup guide allowing new users to
/// choose language (default English, plus Slovak & German), custom color theme,
/// AMOLED dark mode, units, Activity Ideas mode, and starter habits.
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
  static const int _totalSteps = 7;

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
      duration: const Duration(milliseconds: 340),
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
                // Expressive top progress header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 16, 6),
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
                              color: scheme.primaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              l10n.tf('setup_step_of', {
                                'current': _currentStep + 1,
                                'total': _totalSteps,
                              }),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: scheme.onPrimaryContainer,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Expressive animated step dots
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var i = 0; i < _totalSteps; i++) ...[
                                GestureDetector(
                                  onTap: () => _goToStep(i),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 260),
                                    curve: Curves.easeOutCubic,
                                    width: i == _currentStep ? 24 : 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: i <= _currentStep
                                          ? scheme.primary
                                          : scheme.outlineVariant
                                              .withValues(alpha: 0.5),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                                if (i < _totalSteps - 1)
                                  const SizedBox(width: 5),
                              ],
                            ],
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
                      const SizedBox(height: 8),
                      ExpressiveWavyProgress(
                        value: (_currentStep + 1) / _totalSteps,
                        height: 9,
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
                      _ProfileStep(prefs: prefs),
                      _LookAndUnitsStep(prefs: prefs),
                      _DailyGoalsStep(prefs: prefs),
                      _ActivityIdeasStep(prefs: prefs),
                      _StarterHabitsStep(onAddHabit: _promptAddHabit),
                      const _PermissionsStep(),
                    ],
                  ),
                ),

                // Flat Material 3 Expressive bottom action bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Material(
                    color: scheme.surfaceContainerLow,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          if (_currentStep > 0) ...[
                            FilledButton.tonalIcon(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(52, 52),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 12,
                                ),
                              ),
                              onPressed: _finishing
                                  ? null
                                  : () => _goToStep(_currentStep - 1),
                              icon: const Icon(
                                Icons.arrow_back_rounded,
                                size: 19,
                              ),
                              label: Text(l10n.t('common_back')),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 52),
                              ),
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
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        // Organic Material 3 Expressive Welcome Hero
        ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: CustomPaint(
            painter: _ExpressiveHeroBackdropPainter(
              baseColor: scheme.primaryContainer.withValues(
                alpha: brightness == Brightness.dark ? 0.55 : 0.72,
              ),
              blobA: scheme.tertiaryContainer.withValues(alpha: 0.48),
              blobB: scheme.secondaryContainer.withValues(alpha: 0.55),
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const DaylogLogo(size: 56, useThemeColors: false),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.t('setup_welcome_title'),
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: scheme.onPrimaryContainer,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n.t('setup_welcome_body'),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onPrimaryContainer
                                    .withValues(alpha: 0.85),
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),

        // Tactile 3-Card Live Language Switcher (visible above the fold!)
        SectionHeader(
          title: l10n.t('setup_choose_language'),
          subtitle: l10n.t('setup_language_default_hint'),
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
        ),
        Row(
          children: [
            for (var i = 0; i < AppLanguage.values.length; i++) ...[
              Expanded(
                child: _LanguageTileCard(
                  language: AppLanguage.values[i],
                  selected: prefs.language == AppLanguage.values[i],
                  onTap: () {
                    HapticFeedback.selectionClick();
                    notifier.setLanguage(AppLanguage.values[i]);
                  },
                ),
              ),
              if (i < AppLanguage.values.length - 1) const SizedBox(width: 8),
            ],
          ],
        ),

        const SizedBox(height: 14),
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
              title: Text(l10n.t('setup_highlight_offline_title')),
              subtitle: Text(l10n.t('setup_highlight_offline_body')),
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
              title: Text(l10n.t('setup_highlight_optional_title')),
              subtitle: Text(l10n.t('setup_highlight_optional_body')),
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
              title: Text(l10n.t('setup_highlight_neutral_title')),
              subtitle: Text(l10n.t('setup_highlight_neutral_body')),
            ),
          ],
        ),
      ],
    );
  }
}

class _ProfileStep extends ConsumerStatefulWidget {
  const _ProfileStep({required this.prefs});

  final UserPreferences prefs;

  @override
  ConsumerState<_ProfileStep> createState() => _ProfileStepState();
}

class _ProfileStepState extends ConsumerState<_ProfileStep> {
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.prefs.trimmedUserName ?? '',
    );
  }

  @override
  void didUpdateWidget(covariant _ProfileStep oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.prefs.trimmedUserName ?? '';
    if (next != _nameController.text && next.isNotEmpty) {
      _nameController.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prefs = widget.prefs;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final moodTone = SectionColors.mood(theme.brightness);
    final notifier = ref.read(userPreferencesProvider.notifier);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        // Step header
        Row(
          children: [
            ExpressiveIconBadge(
              icon: Icons.person_outline_rounded,
              size: 48,
              iconSize: 24,
              backgroundColor: moodTone.container,
              foregroundColor: moodTone.onContainer,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.t('setup_profile_title'),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.t('setup_profile_sub'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 22),

        // Name field
        Text(
          l10n.t('profile_name_label'),
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _nameController,
          textCapitalization: TextCapitalization.words,
          maxLength: 40,
          decoration: InputDecoration(
            hintText: l10n.t('profile_name_hint'),
            counterText: '',
            prefixIcon: const Icon(Icons.badge_outlined),
            filled: true,
            fillColor: scheme.surfaceContainerLow,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
          ),
          onChanged: (value) => notifier.setUserName(value),
        ),

        const SizedBox(height: 22),

        // Gender selector grid
        Text(
          l10n.t('profile_gender_label'),
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.35,
          children: [
            for (final gender in UserGender.values)
              _GenderChoiceTile(
                gender: gender,
                label: l10n.genderLabel(gender),
                selected: prefs.gender == gender,
                onTap: () {
                  HapticFeedback.selectionClick();
                  notifier.setGender(gender);
                },
              ),
          ],
        ),
      ],
    );
  }
}

class _GenderChoiceTile extends StatelessWidget {
  const _GenderChoiceTile({
    required this.gender,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final UserGender gender;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  IconData get _icon => switch (gender) {
        UserGender.female => Icons.female_rounded,
        UserGender.male => Icons.male_rounded,
        UserGender.other => Icons.transgender_rounded,
        UserGender.preferNotToSay => Icons.remove_circle_outline_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ExpressiveTapScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color:
              selected ? scheme.primaryContainer : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? scheme.primary
                : scheme.outlineVariant.withValues(alpha: 0.3),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              _icon,
              size: 20,
              color: selected
                  ? scheme.onPrimaryContainer
                  : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  color:
                      selected ? scheme.onPrimaryContainer : scheme.onSurface,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageTileCard extends StatelessWidget {
  const _LanguageTileCard({
    required this.language,
    required this.selected,
    required this.onTap,
  });

  final AppLanguage language;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ExpressiveTapScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color:
              selected ? scheme.primaryContainer : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? scheme.primary
                : scheme.outlineVariant.withValues(alpha: 0.35),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? scheme.primary
                        : scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    language.code.toUpperCase(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color:
                          selected ? scheme.onPrimary : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: scheme.primary,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                language.nativeName,
                maxLines: 1,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color:
                      selected ? scheme.onPrimaryContainer : scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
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
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        _StepHeroBanner(
          icon: Icons.palette_rounded,
          title: l10n.t('setup_look_title'),
          subtitle: l10n.t('setup_look_body'),
          trailing: _LiveThemeMiniPreview(prefs: prefs),
        ),
        SectionHeader(
          title: l10n.t('settings_section_appearance'),
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
        ),
        ExpressiveGroup(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.t('settings_theme'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: const Icon(
                            Icons.brightness_auto_rounded,
                            size: 18,
                          ),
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
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    prefs.useDynamicColor
                        ? l10n.t('settings_color_palette_monet_hint')
                        : l10n.t('settings_color_palette_sub'),
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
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
                icon: Icons.auto_awesome_rounded,
              ),
              title: Text(l10n.t('settings_dynamic_color')),
              subtitle: Text(l10n.t('settings_dynamic_color_sub')),
              value: prefs.useDynamicColor,
              onChanged: (value) {
                HapticFeedback.selectionClick();
                notifier.setUseDynamicColor(value);
              },
            ),
            SwitchListTile(
              secondary: const ExpressiveIconBadge(
                icon: Icons.contrast_rounded,
              ),
              title: Text(l10n.t('settings_amoled_dark')),
              subtitle: Text(l10n.t('settings_amoled_dark_sub')),
              value: prefs.amoledDark,
              onChanged: (value) {
                HapticFeedback.selectionClick();
                notifier.setAmoledDark(value);
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.t('appearance_corner_style'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<AppCornerStyle>(
                      showSelectedIcon: false,
                      segments: [
                        for (final style in AppCornerStyle.values)
                          ButtonSegment(
                            value: style,
                            label: Text(l10n.cornerStyleLabel(style)),
                          ),
                      ],
                      selected: {prefs.cornerStyle},
                      onSelectionChanged: (s) {
                        HapticFeedback.selectionClick();
                        notifier.setCornerStyle(s.first);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SectionHeader(title: l10n.t('settings_section_units')),
        ExpressiveGroup(
          children: [
            _SetupUnitRow<WeightUnit>(
              icon: Icons.monitor_weight_outlined,
              tone: SectionColors.body(theme.brightness),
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
              tone: SectionColors.sleep(theme.brightness),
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
              tone: SectionColors.hydration(theme.brightness),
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

class _LiveThemeMiniPreview extends StatelessWidget {
  const _LiveThemeMiniPreview({required this.prefs});

  final UserPreferences prefs;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      width: 68,
      height: 52,
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.primary.withValues(alpha: 0.45),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 12,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Container(
                width: 18,
                height: 12,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DailyGoalsStep extends ConsumerWidget {
  const _DailyGoalsStep({required this.prefs});

  final UserPreferences prefs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final brightness = theme.brightness;
    final notifier = ref.read(userPreferencesProvider.notifier);

    final hydroTone = SectionColors.hydration(brightness);
    final sleepTone = SectionColors.sleep(brightness);
    final actTone = SectionColors.activity(brightness);

    final previewRings = buildDailyTargetRings(
      context: context,
      prefs: prefs,
      hydrationMl: (prefs.targetHydrationMl * 0.78).round(),
      sleepMinutes: (prefs.targetSleepMinutes * 0.92).round(),
      activityMinutes: prefs.targetActivityMinutes,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        _StepHeroBanner(
          icon: Icons.track_changes_rounded,
          title: l10n.t('setup_goals_title'),
          subtitle: l10n.t('setup_goals_body'),
          trailing: ConcentricProgressRings(
            rings: previewRings,
            size: 64,
            strokeWidth: 6.0,
            ringGap: 2.5,
          ),
        ),
        const SizedBox(height: 16),
        ExpressiveGroup(
          surfaceColor: scheme.surfaceContainerLow,
          children: [
            SwitchListTile(
              secondary: ExpressiveIconBadge(
                icon: Icons.track_changes_rounded,
                backgroundColor: hydroTone.container,
                foregroundColor: hydroTone.onContainer,
              ),
              title: Text(l10n.t('targets_sheet_toggle')),
              subtitle: Text(l10n.t('targets_sheet_toggle_sub')),
              value: prefs.dailyTargetsEnabled,
              onChanged: (value) {
                HapticFeedback.selectionClick();
                notifier.setDailyTargetsEnabled(value);
              },
            ),
          ],
        ),
        const SizedBox(height: 14),
        AnimatedOpacity(
          opacity: prefs.dailyTargetsEnabled ? 1.0 : 0.45,
          duration: const Duration(milliseconds: 200),
          child: IgnorePointer(
            ignoring: !prefs.dailyTargetsEnabled,
            child: ExpressiveGroup(
              surfaceColor: scheme.surfaceContainerLow,
              children: [
                _SetupGoalSliderTile(
                  icon: Icons.water_drop_rounded,
                  tone: hydroTone,
                  label: l10n.t('targets_hydration_label'),
                  valueLabel: UnitConverter.formatHydration(
                    prefs.targetHydrationMl,
                    prefs.hydrationUnit,
                  ),
                  value: prefs.targetHydrationMl.toDouble(),
                  min: 500,
                  max: 5000,
                  divisions: 45,
                  onChanged: (v) => notifier.setDailyTargets(
                    hydrationMl: (v / 100).round() * 100,
                  ),
                ),
                _SetupGoalSliderTile(
                  icon: Icons.bedtime_rounded,
                  tone: sleepTone,
                  label: l10n.t('targets_sleep_label'),
                  valueLabel: UnitConverter.formatSleepDuration(
                    prefs.targetSleepMinutes,
                  ),
                  value: prefs.targetSleepMinutes.toDouble(),
                  min: 240,
                  max: 720,
                  divisions: 32,
                  onChanged: (v) => notifier.setDailyTargets(
                    sleepMinutes: (v / 15).round() * 15,
                  ),
                ),
                _SetupGoalSliderTile(
                  icon: Icons.directions_run_rounded,
                  tone: actTone,
                  label: l10n.t('targets_activity_label'),
                  valueLabel: UnitConverter.formatActivityDuration(
                    prefs.targetActivityMinutes,
                  ),
                  value: prefs.targetActivityMinutes.toDouble(),
                  min: 10,
                  max: 180,
                  divisions: 34,
                  onChanged: (v) => notifier.setDailyTargets(
                    activityMinutes: (v / 5).round() * 5,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: prefs.dailyTargetsEnabled
                ? () {
                    HapticFeedback.selectionClick();
                    notifier.resetDailyTargets();
                  }
                : null,
            icon: const Icon(Icons.restart_alt_rounded, size: 18),
            label: Text(l10n.t('targets_reset_defaults')),
          ),
        ),
      ],
    );
  }
}

class _SetupGoalSliderTile extends StatelessWidget {
  const _SetupGoalSliderTile({
    required this.icon,
    required this.tone,
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final IconData icon;
  final CategoryTone tone;
  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressiveIconBadge(
                icon: icon,
                backgroundColor: tone.container,
                foregroundColor: tone.onContainer,
                size: 34,
                iconSize: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: tone.container,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  valueLabel,
                  style: AppTypography.tabular(
                    theme.textTheme.labelLarge?.copyWith(
                      color: tone.onContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: tone.accent,
              thumbColor: tone.accent,
              inactiveTrackColor: tone.container.withValues(alpha: 0.7),
              overlayColor: tone.accent.withValues(alpha: 0.14),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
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
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        _StepHeroBanner(
          icon: Icons.bolt_rounded,
          title: l10n.t('setup_ideas_title'),
          subtitle: l10n.t('setup_ideas_body'),
          tone: activityTone,
        ),
        const SizedBox(height: 16),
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
    final activeCount =
        habitsAsync.valueOrNull?.where((h) => !h.isArchived).length ?? 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        _StepHeroBanner(
          icon: Icons.task_alt_rounded,
          title: l10n.t('setup_habits_title'),
          subtitle: l10n.t('setup_habits_body'),
          tone: habitsTone,
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: habitsTone.container,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              l10n.habitsCount(activeCount),
              style: theme.textTheme.labelMedium?.copyWith(
                color: habitsTone.onContainer,
                fontWeight: FontWeight.w800,
              ),
            ),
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
                        SwitchListTile(
                          secondary: ExpressiveIconBadge(
                            icon: habit.icon,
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
                                .setHabitArchived(habit.id, !checked);
                          },
                        ),
                    ],
                  ),
                const SizedBox(height: 14),
                FilledButton.tonalIcon(
                  onPressed: onAddHabit,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.t('setup_add_custom_habit')),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        ExpressiveSurface(
          radius: 22,
          color: scheme.primaryContainer.withValues(alpha: 0.45),
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ExpressiveIconBadge(
                icon: Icons.auto_awesome_rounded,
                backgroundColor: scheme.primary,
                foregroundColor: scheme.onPrimary,
                size: 34,
                iconSize: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.t('setup_all_set_note'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w500,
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

class _StepHeroBanner extends StatelessWidget {
  const _StepHeroBanner({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.tone,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final CategoryTone? tone;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final containerBg = tone?.container.withValues(alpha: 0.5) ??
        scheme.primaryContainer.withValues(alpha: 0.5);
    final iconBg = tone?.container ?? scheme.primaryContainer;
    final iconFg = tone?.onContainer ?? scheme.onPrimaryContainer;

    return ExpressiveSurface(
      radius: 28,
      color: containerBg,
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ExpressiveIconBadge(
            icon: icon,
            backgroundColor: iconBg,
            foregroundColor: iconFg,
            size: 46,
            iconSize: 24,
            radius: 16,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class _ExpressiveHeroBackdropPainter extends CustomPainter {
  const _ExpressiveHeroBackdropPainter({
    required this.baseColor,
    required this.blobA,
    required this.blobB,
  });

  final Color baseColor;
  final Color blobA;
  final Color blobB;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = baseColor,
    );
    canvas.drawCircle(
      Offset(size.width * 0.92, size.height * 0.12),
      size.height * 0.65,
      Paint()..color = blobA,
    );
    canvas.drawCircle(
      Offset(size.width * 0.12, size.height * 1.05),
      size.height * 0.55,
      Paint()..color = blobB,
    );
  }

  @override
  bool shouldRepaint(covariant _ExpressiveHeroBackdropPainter oldDelegate) {
    return oldDelegate.baseColor != baseColor ||
        oldDelegate.blobA != blobA ||
        oldDelegate.blobB != blobB;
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

    return ExpressiveTapScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected
              ? containerColor.withValues(alpha: 0.48)
              : scheme.surfaceContainerLow,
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
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_off_rounded,
                  color: selected ? accentColor : scheme.outline,
                ),
              ],
            ),
            if (footer != null) footer!,
          ],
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
    this.tone,
  });

  final IconData icon;
  final String title;
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;
  final CategoryTone? tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          ExpressiveIconBadge(
            icon: icon,
            backgroundColor: tone?.container,
            foregroundColor: tone?.onContainer,
          ),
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

/// Step 7: Optional Android permissions hub so notifications (medication &
/// weight-goal reminders), hardware step counter, camera optical PPG pulse,
/// Bluetooth LE heart-rate watches, and offline Screen Time work right away.
class _PermissionsStep extends ConsumerStatefulWidget {
  const _PermissionsStep();

  @override
  ConsumerState<_PermissionsStep> createState() => _PermissionsStepState();
}

class _PermissionsStepState extends ConsumerState<_PermissionsStep>
    with WidgetsBindingObserver {
  final PulseCameraService _cameraService = PulseCameraService();
  final BleHeartRateService _bleService = BleHeartRateService();

  bool _hasNotifications = false;
  bool _cameraSupported = true;
  bool _hasCamera = false;
  bool _bleSupported = true;
  bool _hasBle = false;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshStatuses());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _refreshStatuses();
    }
  }

  Future<void> _refreshStatuses() async {
    if (_checking || !mounted) return;
    _checking = true;
    try {
      final notif = await ref
          .read(medicationReminderServiceProvider)
          .hasNotificationPermission();
      final camStatus = await _cameraService.getStatus();
      final bleStatus = await _bleService.getStatus();
      await ref.read(stepCounterProvider.notifier).refreshAndSync();
      await ref.read(screenTimeProvider.notifier).refreshAndSync();
      if (mounted) {
        setState(() {
          _hasNotifications = notif;
          _cameraSupported = camStatus.supported;
          _hasCamera = camStatus.hasPermission;
          _bleSupported = bleStatus.supported;
          _hasBle = bleStatus.hasPermission;
        });
      }
    } finally {
      _checking = false;
    }
  }

  Future<void> _requestNotifications() async {
    final granted = await ref
        .read(medicationReminderServiceProvider)
        .requestNotificationPermission();
    if (mounted) {
      setState(() => _hasNotifications = granted);
    }
  }

  Future<void> _requestSteps() async {
    await ref.read(stepCounterProvider.notifier).setTrackingEnabled(true);
  }

  Future<void> _requestCamera() async {
    final granted = await _cameraService.requestPermission();
    if (mounted) {
      setState(() => _hasCamera = granted);
    }
  }

  Future<void> _requestBle() async {
    final granted = await _bleService.requestPermission();
    if (mounted) {
      setState(() => _hasBle = granted);
    }
  }

  Future<void> _requestScreenTime() async {
    final hasPerm =
        await ref.read(screenTimeProvider.notifier).setTrackingEnabled(true);
    if (!hasPerm && mounted) {
      await ref.read(screenTimeProvider.notifier).openUsageAccessSettings();
    }
  }

  Future<void> _allowAll() async {
    if (!_hasNotifications) {
      await _requestNotifications();
    }
    if (!mounted) return;
    final steps = ref.read(stepCounterProvider);
    if (steps.sensorAvailable && !steps.isActivelyTracking) {
      await _requestSteps();
    }
    if (!mounted) return;
    if (_cameraSupported && !_hasCamera) {
      await _requestCamera();
    }
    if (!mounted) return;
    if (_bleSupported && !_hasBle) {
      await _requestBle();
    }
    if (!mounted) return;
    final st = ref.read(screenTimeProvider);
    if (!st.isActivelyTracking) {
      await _requestScreenTime();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final brightness = theme.brightness;

    final medsTone = SectionColors.medications(brightness);
    final activityTone = SectionColors.activity(brightness);
    final sleepTone = SectionColors.sleep(brightness);
    final hydroTone = SectionColors.hydration(brightness);
    final pulseTone = SectionColors.notes(brightness);

    final stepStatus = ref.watch(stepCounterProvider);
    final stStatus = ref.watch(screenTimeProvider);

    final stepsGranted = stepStatus.isActivelyTracking;
    final screenTimeGranted = stStatus.isActivelyTracking;
    final allGranted = _hasNotifications &&
        (!stepStatus.sensorAvailable || stepsGranted) &&
        (!_cameraSupported || _hasCamera) &&
        (!_bleSupported || _hasBle) &&
        screenTimeGranted;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        Row(
          children: [
            ExpressiveIconBadge(
              icon: Icons.verified_user_outlined,
              size: 48,
              iconSize: 24,
              backgroundColor: hydroTone.container,
              foregroundColor: hydroTone.onContainer,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.t('setup_permissions_title'),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.t('setup_permissions_sub'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 100% offline privacy reassurance
        ExpressiveSurface(
          color: scheme.secondaryContainer.withValues(alpha: 0.45),
          showBorder: true,
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.shield_outlined,
                size: 20,
                color: scheme.onSecondaryContainer,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.t('setup_permissions_offline_note'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSecondaryContainer,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        if (!allGranted) ...[
          FilledButton.tonalIcon(
            onPressed: _allowAll,
            icon: const Icon(Icons.done_all_rounded, size: 19),
            label: Text(l10n.t('setup_permissions_allow_all')),
          ),
          const SizedBox(height: 14),
        ],

        ExpressiveGroup(
          children: [
            _PermissionRowTile(
              icon: Icons.notifications_active_outlined,
              iconBackground: medsTone.container,
              iconForeground: medsTone.onContainer,
              title: l10n.t('setup_perm_notif_title'),
              subtitle: l10n.t('setup_perm_notif_sub'),
              granted: _hasNotifications,
              actionLabel: l10n.t('setup_perm_allow'),
              grantedLabel: l10n.t('setup_perm_granted'),
              onAction: _requestNotifications,
            ),
            _PermissionRowTile(
              icon: Icons.directions_walk_rounded,
              iconBackground: activityTone.container,
              iconForeground: activityTone.onContainer,
              title: l10n.t('setup_perm_steps_title'),
              subtitle: stepStatus.sensorAvailable
                  ? l10n.t('setup_perm_steps_sub')
                  : l10n.t('steps_sensor_unavailable_msg'),
              granted: stepsGranted,
              disabled: !stepStatus.sensorAvailable,
              actionLabel: l10n.t('setup_perm_allow'),
              grantedLabel: l10n.t('setup_perm_granted'),
              onAction: _requestSteps,
            ),
            _PermissionRowTile(
              icon: Icons.camera_alt_outlined,
              iconBackground: pulseTone.container,
              iconForeground: pulseTone.onContainer,
              title: l10n.t('setup_perm_camera_title'),
              subtitle: l10n.t('setup_perm_camera_sub'),
              granted: _hasCamera,
              disabled: !_cameraSupported,
              actionLabel: l10n.t('setup_perm_allow'),
              grantedLabel: l10n.t('setup_perm_granted'),
              onAction: _requestCamera,
            ),
            _PermissionRowTile(
              icon: Icons.bluetooth_rounded,
              iconBackground: hydroTone.container,
              iconForeground: hydroTone.onContainer,
              title: l10n.t('setup_perm_ble_title'),
              subtitle: l10n.t('setup_perm_ble_sub'),
              granted: _hasBle,
              disabled: !_bleSupported,
              actionLabel: l10n.t('setup_perm_allow'),
              grantedLabel: l10n.t('setup_perm_granted'),
              onAction: _requestBle,
            ),
            _PermissionRowTile(
              icon: Icons.phone_android_rounded,
              iconBackground: sleepTone.container,
              iconForeground: sleepTone.onContainer,
              title: l10n.t('setup_perm_st_title'),
              subtitle: l10n.t('setup_perm_st_sub'),
              granted: screenTimeGranted,
              actionLabel: l10n.t('setup_perm_open_settings'),
              grantedLabel: l10n.t('setup_perm_granted'),
              onAction: _requestScreenTime,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          l10n.t('setup_permissions_optional_footer'),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _PermissionRowTile extends StatelessWidget {
  const _PermissionRowTile({
    required this.icon,
    required this.iconBackground,
    required this.iconForeground,
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.actionLabel,
    required this.grantedLabel,
    required this.onAction,
    this.disabled = false,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconForeground;
  final String title;
  final String subtitle;
  final bool granted;
  final bool disabled;
  final String actionLabel;
  final String grantedLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ExpressiveIconBadge(
            icon: icon,
            backgroundColor: iconBackground,
            foregroundColor: iconForeground,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (granted)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_rounded,
                    size: 15,
                    color: scheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    grantedLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            )
          else
            FilledButton.tonal(
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              onPressed: disabled ? null : onAction,
              child: Text(actionLabel),
            ),
        ],
      ),
    );
  }
}
