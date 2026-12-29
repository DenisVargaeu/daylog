import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/section_colors.dart';
import '../../../shared/models/user_preferences.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../settings/data/preferences_repository.dart';

/// Material 3 Expressive bottom sheet allowing every user to pick which
/// statistics and dashboard sections appear on Home, apply presets, and
/// drag-reorder sections cleanly.
class CustomizeDashboardSheet extends ConsumerWidget {
  const CustomizeDashboardSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => const CustomizeDashboardSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(userPreferencesProvider);
    final notifier = ref.read(userPreferencesProvider.notifier);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final brightness = theme.brightness;
    final sheetHeight = MediaQuery.sizeOf(context).height * 0.86;
    final todayStatsVisible =
        prefs.isDashboardSectionVisible(DashboardSectionId.todayStats);

    return SizedBox(
      height: sheetHeight,
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ExpressiveIconBadge(
                  icon: Icons.dashboard_customize_rounded,
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.t('dashboard_customize_title'),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        l10n.tf('dashboard_customize_settings_sub', {
                          'sections': prefs.visibleDashboardSectionCount,
                          'total': DashboardSectionId.values.length,
                          'stats': prefs.dashboardStats.length,
                        }),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (prefs.isDashboardCustomized)
                  TextButton.icon(
                    onPressed: () async {
                      HapticFeedback.lightImpact();
                      await notifier.resetDashboardLayout();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(l10n.t('dashboard_reset_done')),
                            ),
                          );
                      }
                    },
                    icon: const Icon(Icons.restart_alt_rounded, size: 18),
                    label: Text(l10n.t('common_reset')),
                  ),
                IconButton(
                  tooltip: l10n.t('common_close'),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Divider(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.3),
          ),

          // Scrollable customization content
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              children: [
                Text(
                  l10n.t('dashboard_customize_subtitle'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),

                // Quick layout presets
                Text(
                  l10n.t('dashboard_presets_title'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final preset in DashboardPreset.values)
                      ActionChip(
                        avatar: Icon(
                          _presetIcon(preset),
                          size: 16,
                          color: scheme.primary,
                        ),
                        label: Text(l10n.t(_presetLabelKey(preset))),
                        backgroundColor: scheme.surfaceContainerLow,
                        side: BorderSide(
                          color: scheme.outlineVariant.withValues(alpha: 0.45),
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          notifier.applyDashboardPreset(preset);
                        },
                      ),
                  ],
                ),

                const FlatSectionDivider(height: 28),

                // Today's stats multi-selector
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.t('dashboard_stats_picker_title'),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.t('dashboard_stats_picker_sub'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${prefs.dashboardStats.length} / ${DashboardStatId.values.length}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSecondaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final stat in DashboardStatId.values)
                      Builder(
                        builder: (context) {
                          final selected = prefs.dashboardStats.contains(stat);
                          final tone = _statTone(stat, brightness);
                          return FilterChip(
                            selected: selected,
                            showCheckmark: false,
                            avatar: Icon(
                              selected ? Icons.check_rounded : _statIcon(stat),
                              size: 17,
                              color: selected
                                  ? tone.onContainer
                                  : scheme.onSurfaceVariant,
                            ),
                            label: Text(
                              l10n.t(_statLabelKey(stat)),
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: selected
                                    ? tone.onContainer
                                    : scheme.onSurface,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                            selectedColor: tone.container,
                            backgroundColor: scheme.surfaceContainerLow,
                            side: BorderSide(
                              color: selected
                                  ? tone.accent.withValues(alpha: 0.55)
                                  : scheme.outlineVariant
                                      .withValues(alpha: 0.4),
                            ),
                            onSelected: (value) async {
                              HapticFeedback.selectionClick();
                              await notifier.toggleDashboardStat(stat, value);
                              if (value && !todayStatsVisible) {
                                await notifier.setDashboardSectionVisible(
                                  DashboardSectionId.todayStats,
                                  true,
                                );
                              }
                            },
                          );
                        },
                      ),
                  ],
                ),
                if (!todayStatsVisible) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.t('dashboard_stats_hidden_hint'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                const FlatSectionDivider(height: 28),

                // Dashboard sections visibility + drag-to-reorder
                Text(
                  l10n.t('dashboard_sections_title'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.t('dashboard_sections_sub'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),

                ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  itemCount: prefs.dashboardSectionOrder.length,
                  onReorderItem: (oldIndex, newIndex) {
                    HapticFeedback.selectionClick();
                    notifier.reorderDashboardSections(oldIndex, newIndex);
                  },
                  itemBuilder: (context, index) {
                    final section = prefs.dashboardSectionOrder[index];
                    final visible = section == DashboardSectionId.dailyRings
                        ? (prefs.dailyTargetsEnabled &&
                            prefs.isDashboardSectionVisible(section))
                        : prefs.isDashboardSectionVisible(section);
                    final tone = _sectionTone(section, brightness);

                    return Container(
                      key: ValueKey('dashboard_sec_${section.key}'),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: visible
                            ? scheme.surfaceContainerLow
                            : scheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: scheme.outlineVariant
                              .withValues(alpha: visible ? 0.4 : 0.22),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            ReorderableDragStartListener(
                              index: index,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 8,
                                ),
                                child: Icon(
                                  Icons.drag_handle_rounded,
                                  size: 20,
                                  color: scheme.onSurfaceVariant
                                      .withValues(alpha: 0.75),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            ExpressiveIconBadge(
                              icon: _sectionIcon(section),
                              size: 34,
                              iconSize: 18,
                              backgroundColor: visible
                                  ? tone.container
                                  : scheme.surfaceContainerHigh,
                              foregroundColor: visible
                                  ? tone.onContainer
                                  : scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Opacity(
                                opacity: visible ? 1.0 : 0.62,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.t(_sectionLabelKey(section)),
                                      style:
                                          theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      l10n.t(_sectionSubKey(section)),
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Switch.adaptive(
                              value: visible,
                              onChanged: (value) async {
                                HapticFeedback.selectionClick();
                                await notifier.setDashboardSectionVisible(
                                  section,
                                  value,
                                );
                                if (section == DashboardSectionId.dailyRings &&
                                    value &&
                                    !prefs.dailyTargetsEnabled) {
                                  await notifier.setDailyTargetsEnabled(true);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static IconData _presetIcon(DashboardPreset preset) => switch (preset) {
        DashboardPreset.balanced => Icons.grid_view_rounded,
        DashboardPreset.minimal => Icons.crop_square_rounded,
        DashboardPreset.active => Icons.directions_run_rounded,
        DashboardPreset.wellness => Icons.spa_rounded,
      };

  static String _presetLabelKey(DashboardPreset preset) => switch (preset) {
        DashboardPreset.balanced => 'dashboard_preset_balanced',
        DashboardPreset.minimal => 'dashboard_preset_minimal',
        DashboardPreset.active => 'dashboard_preset_active',
        DashboardPreset.wellness => 'dashboard_preset_wellness',
      };

  static IconData _statIcon(DashboardStatId stat) => switch (stat) {
        DashboardStatId.mood => Icons.mood_rounded,
        DashboardStatId.sleep => Icons.bedtime_rounded,
        DashboardStatId.water => Icons.water_drop_rounded,
        DashboardStatId.energy => Icons.local_fire_department_rounded,
        DashboardStatId.activity => Icons.fitness_center_rounded,
        DashboardStatId.habits => Icons.task_alt_rounded,
        DashboardStatId.weight => Icons.monitor_weight_outlined,
        DashboardStatId.steps => Icons.directions_walk_rounded,
        DashboardStatId.screenTime => Icons.phone_android_rounded,
        DashboardStatId.caffeine => Icons.coffee_rounded,
      };

  static String _statLabelKey(DashboardStatId stat) => switch (stat) {
        DashboardStatId.mood => 'dashboard_stat_mood',
        DashboardStatId.sleep => 'dashboard_stat_sleep',
        DashboardStatId.water => 'dashboard_stat_water',
        DashboardStatId.energy => 'dashboard_stat_energy',
        DashboardStatId.activity => 'dashboard_stat_activity',
        DashboardStatId.habits => 'dashboard_stat_habits',
        DashboardStatId.weight => 'dashboard_stat_weight',
        DashboardStatId.steps => 'dashboard_stat_steps',
        DashboardStatId.screenTime => 'dashboard_stat_screen_time',
        DashboardStatId.caffeine => 'dashboard_stat_caffeine',
      };

  static CategoryTone _statTone(DashboardStatId stat, Brightness brightness) =>
      switch (stat) {
        DashboardStatId.mood => SectionColors.mood(brightness),
        DashboardStatId.sleep => SectionColors.sleep(brightness),
        DashboardStatId.water => SectionColors.hydration(brightness),
        DashboardStatId.energy => SectionColors.food(brightness),
        DashboardStatId.activity => SectionColors.activity(brightness),
        DashboardStatId.habits => SectionColors.habits(brightness),
        DashboardStatId.weight => SectionColors.body(brightness),
        DashboardStatId.steps => SectionColors.activity(brightness),
        DashboardStatId.screenTime => SectionColors.sleep(brightness),
        DashboardStatId.caffeine => SectionColors.food(brightness),
      };

  static IconData _sectionIcon(DashboardSectionId section) => switch (section) {
        DashboardSectionId.todaySummary => Icons.edit_calendar_rounded,
        DashboardSectionId.quickActions => Icons.bolt_rounded,
        DashboardSectionId.dailyRings => Icons.track_changes_rounded,
        DashboardSectionId.quickMood => Icons.mood_rounded,
        DashboardSectionId.todayStats => Icons.grid_view_rounded,
        DashboardSectionId.steps => Icons.directions_walk_rounded,
        DashboardSectionId.screenTime => Icons.phone_android_rounded,
        DashboardSectionId.medications => Icons.medication_rounded,
        DashboardSectionId.reading => Icons.menu_book_rounded,
        DashboardSectionId.weeklyRhythm => Icons.calendar_view_week_rounded,
        DashboardSectionId.highlights => Icons.auto_awesome_rounded,
        DashboardSectionId.recentEntries => Icons.history_rounded,
      };

  static String _sectionLabelKey(DashboardSectionId section) =>
      switch (section) {
        DashboardSectionId.todaySummary => 'dashboard_sec_today_summary',
        DashboardSectionId.quickActions => 'dashboard_sec_quick_actions',
        DashboardSectionId.dailyRings => 'dashboard_sec_daily_rings',
        DashboardSectionId.quickMood => 'dashboard_sec_quick_mood',
        DashboardSectionId.todayStats => 'dashboard_sec_today_stats',
        DashboardSectionId.steps => 'dashboard_sec_steps',
        DashboardSectionId.screenTime => 'dashboard_sec_screen_time',
        DashboardSectionId.medications => 'dashboard_sec_medications',
        DashboardSectionId.reading => 'dashboard_sec_reading',
        DashboardSectionId.weeklyRhythm => 'dashboard_sec_weekly_rhythm',
        DashboardSectionId.highlights => 'dashboard_sec_highlights',
        DashboardSectionId.recentEntries => 'dashboard_sec_recent_entries',
      };

  static String _sectionSubKey(DashboardSectionId section) => switch (section) {
        DashboardSectionId.todaySummary => 'dashboard_sec_today_summary_sub',
        DashboardSectionId.quickActions => 'dashboard_sec_quick_actions_sub',
        DashboardSectionId.dailyRings => 'dashboard_sec_daily_rings_sub',
        DashboardSectionId.quickMood => 'dashboard_sec_quick_mood_sub',
        DashboardSectionId.todayStats => 'dashboard_sec_today_stats_sub',
        DashboardSectionId.steps => 'dashboard_sec_steps_sub',
        DashboardSectionId.screenTime => 'dashboard_sec_screen_time_sub',
        DashboardSectionId.medications => 'dashboard_sec_medications_sub',
        DashboardSectionId.reading => 'dashboard_sec_reading_sub',
        DashboardSectionId.weeklyRhythm => 'dashboard_sec_weekly_rhythm_sub',
        DashboardSectionId.highlights => 'dashboard_sec_highlights_sub',
        DashboardSectionId.recentEntries => 'dashboard_sec_recent_entries_sub',
      };

  static CategoryTone _sectionTone(
    DashboardSectionId section,
    Brightness brightness,
  ) =>
      switch (section) {
        DashboardSectionId.todaySummary => SectionColors.notes(brightness),
        DashboardSectionId.quickActions => SectionColors.hydration(brightness),
        DashboardSectionId.dailyRings => SectionColors.hydration(brightness),
        DashboardSectionId.quickMood => SectionColors.mood(brightness),
        DashboardSectionId.todayStats => SectionColors.habits(brightness),
        DashboardSectionId.steps => SectionColors.activity(brightness),
        DashboardSectionId.screenTime => SectionColors.sleep(brightness),
        DashboardSectionId.medications => SectionColors.medications(brightness),
        DashboardSectionId.reading => SectionColors.reading(brightness),
        DashboardSectionId.weeklyRhythm => SectionColors.sleep(brightness),
        DashboardSectionId.highlights => SectionColors.food(brightness),
        DashboardSectionId.recentEntries => SectionColors.body(brightness),
      };
}
