import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/section_colors.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../shared/models/user_preferences.dart';
import '../../../shared/widgets/daily_target_rings.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../data/preferences_repository.dart';

/// Material 3 Expressive bottom sheet to customize optional personal daily
/// targets (hydration, sleep, activity) and toggle concentric target rings.
class DailyTargetsSheet extends ConsumerStatefulWidget {
  const DailyTargetsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => const DailyTargetsSheet(),
    );
  }

  @override
  ConsumerState<DailyTargetsSheet> createState() => _DailyTargetsSheetState();
}

class _DailyTargetsSheetState extends ConsumerState<DailyTargetsSheet> {
  late bool _enabled;
  late int _hydrationMl;
  late int _sleepMinutes;
  late int _activityMinutes;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(userPreferencesProvider);
    _enabled = prefs.dailyTargetsEnabled;
    _hydrationMl = prefs.targetHydrationMl;
    _sleepMinutes = prefs.targetSleepMinutes;
    _activityMinutes = prefs.targetActivityMinutes;
  }

  Future<void> _save() async {
    await ref.read(userPreferencesProvider.notifier).setDailyTargets(
          enabled: _enabled,
          hydrationMl: _hydrationMl,
          sleepMinutes: _sleepMinutes,
          activityMinutes: _activityMinutes,
        );
    if (mounted) Navigator.of(context).pop();
  }

  void _resetDefaults() {
    HapticFeedback.selectionClick();
    setState(() {
      _hydrationMl = UserPreferences.defaultTargetHydrationMl;
      _sleepMinutes = UserPreferences.defaultTargetSleepMinutes;
      _activityMinutes = UserPreferences.defaultTargetActivityMinutes;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final prefs = ref.watch(userPreferencesProvider);
    final brightness = theme.brightness;

    final hydroTone = SectionColors.hydration(brightness);
    final sleepTone = SectionColors.sleep(brightness);
    final actTone = SectionColors.activity(brightness);

    final previewPrefs = prefs.copyWith(
      dailyTargetsEnabled: _enabled,
      targetHydrationMl: _hydrationMl,
      targetSleepMinutes: _sleepMinutes,
      targetActivityMinutes: _activityMinutes,
    );
    final previewRings = buildDailyTargetRings(
      context: context,
      prefs: previewPrefs,
      hydrationMl: (_hydrationMl * 0.78).round(),
      sleepMinutes: (_sleepMinutes * 0.92).round(),
      activityMinutes: (_activityMinutes * 1.0).round(),
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ConcentricProgressRings(
                  rings: previewRings,
                  size: 56,
                  strokeWidth: 5.5,
                  ringGap: 2.5,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.t('targets_sheet_title'),
                        style: theme.textTheme.titleLarge,
                      ),
                      Text(
                        l10n.t('targets_neutral_note'),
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
            Material(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: SwitchListTile(
                title: Text(l10n.t('targets_sheet_toggle')),
                subtitle: Text(l10n.t('targets_sheet_toggle_sub')),
                value: _enabled,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  setState(() => _enabled = v);
                },
              ),
            ),
            AnimatedOpacity(
              opacity: _enabled ? 1.0 : 0.45,
              duration: const Duration(milliseconds: 200),
              child: IgnorePointer(
                ignoring: !_enabled,
                child: Column(
                  children: [
                    const SizedBox(height: 18),
                    _TargetSliderRow(
                      icon: Icons.water_drop_rounded,
                      tone: hydroTone,
                      label: l10n.t('targets_hydration_label'),
                      valueLabel: UnitConverter.formatHydration(
                        _hydrationMl,
                        prefs.hydrationUnit,
                      ),
                      value: _hydrationMl.toDouble(),
                      min: 500,
                      max: 5000,
                      divisions: 45, // 100 ml steps
                      onChanged: (v) => setState(
                          () => _hydrationMl = (v / 100).round() * 100),
                    ),
                    const FlatSectionDivider(height: 20),
                    _TargetSliderRow(
                      icon: Icons.bedtime_rounded,
                      tone: sleepTone,
                      label: l10n.t('targets_sleep_label'),
                      valueLabel:
                          UnitConverter.formatSleepDuration(_sleepMinutes),
                      value: _sleepMinutes.toDouble(),
                      min: 240, // 4h
                      max: 720, // 12h
                      divisions: 32, // 15 min steps
                      onChanged: (v) =>
                          setState(() => _sleepMinutes = (v / 15).round() * 15),
                    ),
                    const FlatSectionDivider(height: 20),
                    _TargetSliderRow(
                      icon: Icons.directions_run_rounded,
                      tone: actTone,
                      label: l10n.t('targets_activity_label'),
                      valueLabel: UnitConverter.formatActivityDuration(
                        _activityMinutes,
                      ),
                      value: _activityMinutes.toDouble(),
                      min: 10,
                      max: 180,
                      divisions: 34, // 5 min steps
                      onChanged: (v) => setState(
                          () => _activityMinutes = (v / 5).round() * 5),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                TextButton(
                  onPressed: _enabled ? _resetDefaults : null,
                  child: Text(l10n.t('targets_reset_defaults')),
                ),
                const Spacer(),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.t('common_cancel')),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: Text(l10n.t('common_save')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TargetSliderRow extends StatelessWidget {
  const _TargetSliderRow({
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
    return Column(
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
        const SizedBox(height: 6),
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
    );
  }
}
