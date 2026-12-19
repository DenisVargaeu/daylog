import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/section_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/version/app_version.dart';
import '../../../shared/widgets/daylog_logo.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../journal/data/journal_repository.dart';
import '../../settings/data/preferences_repository.dart';
import '../../settings/presentation/food_catalog_sheet.dart';
import '../../settings/presentation/habits_management_sheet.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../settings/presentation/theme_picker_widgets.dart';
import '../../suggestions/domain/activity_suggestion_engine.dart';

/// Clean flat Material 3 Expressive hub for secondary destinations (History,
/// Activity Ideas, Habits & Food catalogs, Theme, Settings, Privacy, About),
/// keeping the bottom navigation bar spacious with only 4 top-level tabs.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;

    final prefs = ref.watch(userPreferencesProvider);
    final statsAsync = ref.watch(databaseStatsProvider);
    final habitsAsync = ref.watch(activeHabitsProvider);
    final foodsAsync = ref.watch(activeFoodItemsProvider);
    final medsAsync = ref.watch(activeMedicationsProvider);
    final todayAsync = ref.watch(todayRecordProvider);
    final latestWeight = ref.watch(latestWeightProvider);
    final versionInfo =
        ref.watch(appVersionProvider).valueOrNull ?? AppVersionInfo.fallback;

    final sleepTone = SectionColors.sleep(brightness);
    final activityTone = SectionColors.activity(brightness);
    final medsTone = SectionColors.medications(brightness);
    final habitsTone = SectionColors.habits(brightness);
    final foodTone = SectionColors.food(brightness);
    final moodTone = SectionColors.mood(brightness);

    final today = DaylogDateUtils.today();
    final activeMeds = medsAsync.valueOrNull ?? const [];
    var todayMedTotal = 0;
    var todayMedTaken = 0;
    final takenSlots = {
      for (final log in todayAsync.valueOrNull?.medicationLogs ?? const [])
        log.slotKey,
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
      todayRecord: todayAsync.valueOrNull,
      mode: prefs.suggestionMode,
      extraMarginKcal: prefs.extraActivityMarginKcal,
      userWeightKg: prefs.useWeightForEstimates ? latestWeight?.weightKg : null,
    );

    final ideasSubtitle = plan.isDisabled
        ? l10n.t('mode_off')
        : (!plan.hasFoodLogged
            ? l10n.t('more_ideas_sub')
            : (plan.isTargetMet
                ? l10n.t('ideas_balanced_hero')
                : l10n.tf('ideas_left_to_offset', {
                    'kcal': plan.remainingKcal,
                  })));

    final historySubtitle = statsAsync.when(
      loading: () => l10n.t('more_history_sub'),
      error: (_, __) => l10n.t('more_history_sub'),
      data: (stats) => stats.entryCount > 0
          ? '${l10n.entriesCount(stats.entryCount)} · ${l10n.t('more_history_sub')}'
          : l10n.t('more_history_sub'),
    );

    final habitsCount = habitsAsync.valueOrNull?.length ?? 0;
    final foodsCount = foodsAsync.valueOrNull?.length ?? 0;
    final themeSummary = prefs.useDynamicColor
        ? l10n.t('settings_dynamic_color')
        : l10n.colorThemeLabel(prefs.colorTheme);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('nav_more')),
        actions: [
          IconButton(
            tooltip: l10n.t('theme_quick_title'),
            onPressed: () => ThemeQuickPickerSheet.show(context),
            icon: Icon(
              Icons.palette_outlined,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListTileTheme(
        data: const ListTileThemeData(
          contentPadding: EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        ),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 36),
          children: [
            SectionHeader(
              title: l10n.t('more_section_explore'),
              padding: const EdgeInsets.only(top: 6, bottom: 6),
            ),
            ExpressiveGroup(
              children: [
                ListTile(
                  leading: ExpressiveIconBadge(
                    icon: Icons.calendar_month_rounded,
                    backgroundColor: sleepTone.container,
                    foregroundColor: sleepTone.onContainer,
                  ),
                  title: Text(l10n.t('nav_history')),
                  subtitle: Text(
                    historySubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.go('/more/history'),
                ),
                ListTile(
                  leading: ExpressiveIconBadge(
                    icon: Icons.bolt_rounded,
                    backgroundColor: activityTone.container,
                    foregroundColor: activityTone.onContainer,
                  ),
                  title: Text(l10n.t('ideas_title')),
                  subtitle: Text(
                    ideasSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.go('/more/ideas'),
                ),
                ListTile(
                  leading: ExpressiveIconBadge(
                    icon: Icons.medication_rounded,
                    backgroundColor: medsTone.container,
                    foregroundColor: medsTone.onContainer,
                  ),
                  title: Text(l10n.t('med_title')),
                  subtitle: Text(
                    medsSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.go('/more/medications'),
                ),
              ],
            ),
            const FlatSectionDivider(height: 24),
            SectionHeader(
              title: l10n.t('more_section_manage'),
              padding: const EdgeInsets.only(bottom: 6),
            ),
            ExpressiveGroup(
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
                    icon: Icons.palette_rounded,
                    backgroundColor: moodTone.container,
                    foregroundColor: moodTone.onContainer,
                  ),
                  title: Text(l10n.t('theme_quick_title')),
                  subtitle: Text(
                    prefs.amoledDark
                        ? '$themeSummary · ${l10n.t('settings_amoled_dark')}'
                        : '$themeSummary · ${l10n.themeModeLabel(prefs.themeMode)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => ThemeQuickPickerSheet.show(context),
                ),
              ],
            ),
            const FlatSectionDivider(height: 24),
            SectionHeader(
              title: l10n.t('more_section_app'),
              padding: const EdgeInsets.only(bottom: 6),
            ),
            ExpressiveGroup(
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
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/settings/about'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
