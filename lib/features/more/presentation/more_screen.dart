import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/motion/daylog_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/section_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../core/version/app_version.dart';
import '../../../shared/widgets/daily_target_rings.dart';
import '../../../shared/widgets/daylog_logo.dart';
import '../../../shared/widgets/daylog_motion_widgets.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../journal/data/journal_repository.dart';
import '../../modules/data/module_repository.dart';
import '../../screen_time/data/screen_time_service.dart';
import '../../security/data/app_lock_service.dart';
import '../../settings/data/preferences_repository.dart';
import '../../settings/presentation/daily_targets_sheet.dart';
import '../../settings/presentation/food_catalog_sheet.dart';
import '../../settings/presentation/habits_management_sheet.dart';
import '../../settings/presentation/theme_picker_widgets.dart';
import '../../steps/data/step_counter_service.dart';
import '../../suggestions/domain/activity_suggestion_engine.dart';

/// Organized Material 3 Expressive hub for secondary tools, catalogs,
/// appearance shortcuts, and app settings.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final visualStyle = DaylogVisualStyle.of(context);

    final prefs = ref.watch(userPreferencesProvider);
    final lockState = ref.watch(appLockProvider);
    final habitsAsync = ref.watch(activeHabitsProvider);
    final foodsAsync = ref.watch(activeFoodItemsProvider);
    final moduleBundle = ref.watch(activeModuleBundleProvider);
    final medsAsync = ref.watch(activeMedicationsProvider);
    final todayAsync = ref.watch(todayRecordProvider);
    final stepStatus = ref.watch(stepCounterProvider);
    final stStatus = ref.watch(screenTimeProvider);
    final latestWeight = ref.watch(latestWeightProvider);
    final versionInfo =
        ref.watch(appVersionProvider).valueOrNull ?? AppVersionInfo.fallback;

    final activityTone = SectionColors.activity(brightness);
    final medsTone = SectionColors.medications(brightness);
    final hydroTone = SectionColors.hydration(brightness);
    final habitsTone = SectionColors.habits(brightness);
    final foodTone = SectionColors.food(brightness);
    final moodTone = SectionColors.mood(brightness);
    final sleepTone = SectionColors.sleep(brightness);
    final pulseTone = SectionColors.notes(brightness);

    final today = DaylogDateUtils.today();
    final todayKey = DaylogDateUtils.toDateKey(today);
    if (ref.read(currentDateKeyProvider) != todayKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (ref.read(currentDateKeyProvider) != todayKey) {
          ref.read(currentDateKeyProvider.notifier).state = todayKey;
        }
      });
    }
    final todayRecord = todayAsync.valueOrNull;
    final todayPulse = todayRecord?.pulseBpm;
    final pulseSubtitle = todayPulse != null
        ? '$todayPulse BPM · ${l10n.t('common_today')}'
        : l10n.t('pulse_more_sub');
    final todaySteps = math.max(todayRecord?.steps ?? 0, stepStatus.todaySteps);
    final stepsSubtitle = stepStatus.isActivelyTracking
        ? l10n.tf('steps_more_active_sub', {
            'steps': UnitConverter.formatStepsCount(todaySteps),
            'goal': UnitConverter.formatStepsCount(prefs.targetDailySteps),
          })
        : (todaySteps > 0
            ? '${UnitConverter.formatStepsCount(todaySteps)} ${l10n.t('steps_unit')}'
            : l10n.t('steps_more_sub'));

    final todayScreenTime = math.max(
      todayRecord?.screenTimeMinutes ?? 0,
      stStatus.todayMinutes,
    );
    final screenTimeSubtitle = stStatus.isActivelyTracking
        ? l10n.tf('st_more_active_sub', {
            'dur': todayScreenTime > 0
                ? UnitConverter.formatSleepDuration(todayScreenTime)
                : '0m',
          })
        : (todayScreenTime > 0
            ? UnitConverter.formatSleepDuration(todayScreenTime)
            : l10n.t('st_more_sub'));
    final activeMeds = medsAsync.valueOrNull ?? const [];
    var todayMedTotal = 0;
    var todayMedTaken = 0;
    final takenSlots = {
      for (final log in todayRecord?.medicationLogs ?? const []) log.slotKey,
    };
    for (final med in activeMeds) {
      if (!med.isScheduledForDate(today)) continue;
      for (final time in med.scheduleTimes) {
        todayMedTotal++;
        if (takenSlots.contains('${med.id}@$time')) {
          todayMedTaken++;
        }
      }
    }
    final medsSubtitle = todayMedTotal > 0
        ? l10n.tf('med_today_progress', {
            'done': todayMedTaken,
            'total': todayMedTotal,
          })
        : l10n.t('more_med_sub');

    final plan = ActivitySuggestionEngine.compute(
      todayRecord: todayRecord,
      mode: prefs.suggestionMode,
      extraMarginKcal: prefs.extraActivityMarginKcal,
      userWeightKg: prefs.useWeightForEstimates ? latestWeight?.weightKg : null,
    );

    final ideasSubtitle = plan.isDisabled
        ? l10n.t('mode_off')
        : (!plan.hasFoodLogged
            ? l10n.suggestionModeLabel(prefs.suggestionMode)
            : (plan.isTargetMet
                ? l10n.t('ideas_balanced_hero')
                : l10n.tf('ideas_left_to_offset', {
                    'kcal': plan.remainingKcal,
                  })));

    final todayRings = buildDailyTargetRings(
      context: context,
      prefs: prefs,
      hydrationMl: todayRecord?.hydrationMl,
      sleepMinutes: todayRecord?.sleepMinutes,
      activityMinutes: todayRecord != null && todayRecord.activities.isNotEmpty
          ? todayRecord.totalActivityMinutes
          : null,
    );
    final closedRings = todayRings.where((r) => r.isReached).length;

    final targetsSubtitle = prefs.dailyTargetsEnabled
        ? '${UnitConverter.formatHydration(prefs.targetHydrationMl, prefs.hydrationUnit)} · ${UnitConverter.formatSleepDuration(prefs.targetSleepMinutes)}'
        : l10n.t('mode_off');

    final habitsCount = habitsAsync.valueOrNull?.length ?? 0;
    final foodsCount = foodsAsync.valueOrNull?.length ?? 0;
    final themeSummary = prefs.useDynamicColor
        ? l10n.t('settings_dynamic_color')
        : l10n.colorThemeLabel(prefs.colorTheme);
    final userName = prefs.trimmedUserName;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('nav_more')),
        actions: [
          IconButton(
            tooltip: l10n.t('nav_settings'),
            onPressed: () => context.go('/more/settings'),
            icon: Icon(
              Icons.settings_outlined,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 36),
        children: [
          // 1. Organized Profile & Status Hero Card
          DaylogStaggeredReveal(
            index: 0,
            child: ExpressiveSurface(
              color: scheme.surfaceContainerLow,
              showBorder: true,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (userName != null)
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            userName.characters.first.toUpperCase(),
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: scheme.onPrimaryContainer,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        )
                      else
                        const DaylogLogo(size: 46, useThemeColors: true),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              userName ?? 'Daylog',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'v${versionInfo.displayVersion} · $themeSummary',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        onPressed: () => ThemeQuickPickerSheet.show(context),
                        icon: const Icon(Icons.palette_outlined, size: 17),
                        label: Text(l10n.themeModeLabel(prefs.themeMode)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _StatusChipPill(
                        icon: Icons.shield_outlined,
                        label: l10n.t('more_hero_offline_badge'),
                        backgroundColor: scheme.surfaceContainerHighest,
                        foregroundColor: scheme.onSurfaceVariant,
                      ),
                      if (prefs.dailyTargetsEnabled)
                        _StatusChipPill(
                          icon: Icons.track_changes_rounded,
                          label: '${l10n.t('targets_title')}: $closedRings/3',
                          backgroundColor: hydroTone.container,
                          foregroundColor: hydroTone.onContainer,
                        ),
                      if (lockState.isEnabled)
                        _StatusChipPill(
                          icon: Icons.lock_outline_rounded,
                          label: l10n.t('more_hero_lock_on'),
                          backgroundColor: sleepTone.container,
                          foregroundColor: sleepTone.onContainer,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // 2. Quick Tools Visual Hub (3x2 grid)
          SectionHeader(
            title: l10n.t('more_quick_tools'),
            padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          DaylogStaggeredReveal(
            index: 1,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _MoreToolCard(
                      icon: Icons.directions_walk_rounded,
                      tone: activityTone,
                      title: l10n.t('steps_title'),
                      subtitle: stepsSubtitle,
                      badge: stepStatus.isActivelyTracking || todaySteps > 0
                          ? UnitConverter.formatStepsCount(todaySteps)
                          : null,
                      radius: visualStyle.containerRadius,
                      highContrast: visualStyle.highContrastBorders,
                      onTap: () => context.go('/more/steps'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MoreToolCard(
                      icon: Icons.phone_android_rounded,
                      tone: sleepTone,
                      title: l10n.t('st_title'),
                      subtitle: screenTimeSubtitle,
                      badge: stStatus.isActivelyTracking || todayScreenTime > 0
                          ? (todayScreenTime > 0
                              ? UnitConverter.formatSleepDuration(
                                  todayScreenTime,
                                )
                              : '0m')
                          : null,
                      radius: visualStyle.containerRadius,
                      highContrast: visualStyle.highContrastBorders,
                      onTap: () => context.go('/more/screen-time'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          DaylogStaggeredReveal(
            index: 2,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _MoreToolCard(
                      icon: Icons.medication_rounded,
                      tone: medsTone,
                      title: l10n.t('med_title'),
                      subtitle: medsSubtitle,
                      badge: todayMedTotal > 0
                          ? '$todayMedTaken/$todayMedTotal'
                          : null,
                      radius: visualStyle.containerRadius,
                      highContrast: visualStyle.highContrastBorders,
                      onTap: () => context.go('/more/medications'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MoreToolCard(
                      icon: Icons.bolt_rounded,
                      tone: activityTone,
                      title: l10n.t('ideas_title'),
                      subtitle: ideasSubtitle,
                      radius: visualStyle.containerRadius,
                      highContrast: visualStyle.highContrastBorders,
                      onTap: () => context.go('/more/ideas'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          DaylogStaggeredReveal(
            index: 2,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _MoreToolCard(
                      icon: Icons.track_changes_rounded,
                      tone: hydroTone,
                      title: l10n.t('targets_settings_title'),
                      subtitle: targetsSubtitle,
                      badge:
                          prefs.dailyTargetsEnabled ? '$closedRings/3' : null,
                      radius: visualStyle.containerRadius,
                      highContrast: visualStyle.highContrastBorders,
                      onTap: () => DailyTargetsSheet.show(context),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MoreToolCard(
                      icon: Icons.palette_rounded,
                      tone: moodTone,
                      title: l10n.t('theme_quick_title'),
                      subtitle: prefs.amoledDark
                          ? '$themeSummary · AMOLED'
                          : '$themeSummary · ${l10n.cornerStyleLabel(prefs.cornerStyle)}',
                      radius: visualStyle.containerRadius,
                      highContrast: visualStyle.highContrastBorders,
                      onTap: () => ThemeQuickPickerSheet.show(context),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),
          DaylogStaggeredReveal(
            index: 3,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _MoreToolCard(
                      icon: Icons.favorite_rounded,
                      tone: pulseTone,
                      title: l10n.t('pulse_title'),
                      subtitle: pulseSubtitle,
                      badge: todayPulse != null ? '$todayPulse BPM' : null,
                      radius: visualStyle.containerRadius,
                      highContrast: visualStyle.highContrastBorders,
                      onTap: () => context.go('/more/pulse'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MoreToolCard(
                      icon: Icons.extension_rounded,
                      tone: habitsTone,
                      title: l10n.t('modules_title'),
                      subtitle: moduleBundle.enabledModuleCount > 0
                          ? l10n.tf('modules_more_active_sub', {
                              'count': moduleBundle.enabledModuleCount,
                            })
                          : l10n.t('modules_more_sub'),
                      badge: moduleBundle.enabledModuleCount > 0
                          ? '${moduleBundle.enabledModuleCount}'
                          : null,
                      radius: visualStyle.containerRadius,
                      highContrast: visualStyle.highContrastBorders,
                      onTap: () => context.go('/more/modules'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),
          DaylogStaggeredReveal(
            index: 4,
            child: _MoreToolCard(
              icon: Icons.air_rounded,
              tone: hydroTone,
              title: l10n.t('breath_title'),
              subtitle: l10n.t('breath_more_sub'),
              badge: 'BLE',
              radius: visualStyle.containerRadius,
              highContrast: visualStyle.highContrastBorders,
              onTap: () => context.go('/more/breathing'),
            ),
          ),

          // 3. Catalogs & Setup Group
          SectionHeader(
            title: l10n.t('more_catalogs_section'),
            padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
          ),
          ExpressiveGroup(
            surfaceColor: scheme.surfaceContainerLow,
            children: [
              ListTile(
                leading: ExpressiveIconBadge(
                  icon: Icons.task_alt_rounded,
                  backgroundColor: habitsTone.container,
                  foregroundColor: habitsTone.onContainer,
                ),
                title: Text(l10n.t('settings_manage_habits')),
                subtitle: Text(
                  habitsCount > 0
                      ? l10n.habitsCount(habitsCount)
                      : l10n.t('settings_manage_habits_sub'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => HabitsManagementSheet.show(context),
              ),
              ListTile(
                leading: ExpressiveIconBadge(
                  icon: Icons.restaurant_menu_rounded,
                  backgroundColor: foodTone.container,
                  foregroundColor: foodTone.onContainer,
                ),
                title: Text(l10n.t('settings_food_db')),
                subtitle: Text(
                  foodsCount > 0
                      ? '$foodsCount · ${l10n.t('settings_food_db_sub')}'
                      : l10n.t('settings_food_db_sub'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => FoodCatalogSheet.show(context),
              ),
              ListTile(
                leading: ExpressiveIconBadge(
                  icon: Icons.auto_fix_high_rounded,
                  backgroundColor: sleepTone.container,
                  foregroundColor: sleepTone.onContainer,
                ),
                title: Text(l10n.t('settings_setup_guide')),
                subtitle: Text(
                  l10n.t('more_setup_replay_sub'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/setup?replay=true'),
              ),
            ],
          ),

          // 4. App & Preferences Group
          SectionHeader(
            title: l10n.t('more_section_app'),
            padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
          ),
          ExpressiveGroup(
            surfaceColor: scheme.surfaceContainerLow,
            children: [
              ListTile(
                leading: const ExpressiveIconBadge(
                  icon: Icons.settings_rounded,
                ),
                title: Text(l10n.t('nav_settings')),
                subtitle: Text(
                  l10n.t('more_settings_sub'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.go('/more/settings'),
              ),
              ListTile(
                leading: const ExpressiveIconBadge(
                  icon: Icons.shield_outlined,
                ),
                title: Text(l10n.t('settings_privacy_info')),
                subtitle: Text(
                  l10n.t('settings_offline_banner'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/settings/privacy'),
              ),
              ListTile(
                leading: const DaylogLogo(size: 32, useThemeColors: true),
                title: Text(l10n.t('settings_about')),
                subtitle: Text(
                  l10n.tf('settings_about_sub_fallback', {
                    'version': versionInfo.displayVersion,
                  }),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'v${versionInfo.displayVersion}',
                    style: AppTypography.tabular(
                      theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                onTap: () => context.push('/settings/about'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MoreToolCard extends StatelessWidget {
  const _MoreToolCard({
    required this.icon,
    required this.tone,
    required this.title,
    required this.subtitle,
    this.badge,
    required this.radius,
    required this.highContrast,
    required this.onTap,
  });

  final IconData icon;
  final CategoryTone tone;
  final String title;
  final String subtitle;
  final String? badge;
  final double radius;
  final bool highContrast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final borderRadius = BorderRadius.circular(radius);

    return DaylogSpringPress(
      onTap: onTap,
      pressedScale: DaylogMotion.pressScaleCard,
      child: Material(
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: BorderSide(
            color: highContrast
                ? tone.accent.withValues(alpha: 0.55)
                : scheme.outlineVariant.withValues(alpha: 0.24),
            width: 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ExpressiveIconBadge(
                    icon: icon,
                    backgroundColor: tone.container,
                    foregroundColor: tone.onContainer,
                    size: 38,
                    iconSize: 20,
                  ),
                  const Spacer(),
                  if (badge != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: tone.container,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badge!,
                        style: AppTypography.tabular(
                          theme.textTheme.labelSmall?.copyWith(
                            color: tone.onContainer,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    )
                  else
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 13,
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChipPill extends StatelessWidget {
  const _StatusChipPill({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foregroundColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
