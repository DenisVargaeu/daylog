import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/section_colors.dart';
import '../../../../core/utils/unit_converter.dart';
import '../../../../shared/models/user_preferences.dart';
import '../../../../shared/widgets/expressive_section.dart';
import '../../domain/insights_calculator.dart';

/// Calm, neutral, 100% offline "Patterns & Correlations" card displayed inside
/// Analytics whenever the user has sufficient paired daily records.
class OfflineInsightsCard extends StatelessWidget {
  const OfflineInsightsCard({
    super.key,
    required this.snapshot,
    required this.prefs,
  });

  final OfflineInsightsSnapshot snapshot;
  final UserPreferences prefs;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final tone = SectionColors.sleep(brightness);

    return ExpressiveSurface(
      color: scheme.surfaceContainerLow,
      showBorder: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressiveIconBadge(
                icon: Icons.insights_rounded,
                backgroundColor: tone.container,
                foregroundColor: tone.onContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.t('insights_title'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      l10n.t('insights_sub'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!snapshot.hasInsights)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                l10n.tf('insights_empty', {
                  'days': '${snapshot.analyzedDaysCount}',
                }),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            )
          else ...[
            for (var i = 0; i < snapshot.insights.length; i++) ...[
              _InsightRowCard(
                insight: snapshot.insights[i],
                prefs: prefs,
              ),
              if (i < snapshot.insights.length - 1) const SizedBox(height: 10),
            ],
            const SizedBox(height: 10),
            Text(
              l10n.t('insights_disclaimer'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontSize: 11.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InsightRowCard extends StatelessWidget {
  const _InsightRowCard({
    required this.insight,
    required this.prefs,
  });

  final PersonalInsight insight;
  final UserPreferences prefs;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;

    final (IconData icon, CategoryTone tone, String headline, String compare) =
        _describeInsight(l10n, brightness);

    final deltaLabel = _formatDelta(l10n);

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExpressiveIconBadge(
            icon: icon,
            size: 36,
            iconSize: 18,
            backgroundColor: tone.container,
            foregroundColor: tone.onContainer,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        headline,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: tone.container,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        deltaLabel,
                        style: AppTypography.tabular(
                          TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: tone.onContainer,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  compare,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatMetric(double value) {
    return switch (insight.metricUnit) {
      InsightMetricUnit.moodScore => '${value.toStringAsFixed(1)}/5',
      InsightMetricUnit.sleepMinutes =>
        UnitConverter.formatSleepDuration(value.round()),
      InsightMetricUnit.pulseBpm => '${value.round()} BPM',
    };
  }

  String _formatDelta(AppLocalizations l10n) {
    final d = insight.delta;
    final sign = d >= 0 ? '+' : '−';
    final abs = d.abs();
    return switch (insight.metricUnit) {
      InsightMetricUnit.moodScore => '$sign${abs.toStringAsFixed(1)}',
      InsightMetricUnit.sleepMinutes =>
        '$sign${abs.round()} ${l10n.t('breath_min_unit')}',
      InsightMetricUnit.pulseBpm => '$sign${abs.round()} BPM',
    };
  }

  (IconData, CategoryTone, String, String) _describeInsight(
    AppLocalizations l10n,
    Brightness brightness,
  ) {
    final valA = _formatMetric(insight.groupAMean);
    final valB = _formatMetric(insight.groupBMean);
    final nA = '${insight.groupACount}';
    final nB = '${insight.groupBCount}';

    return switch (insight.kind) {
      PersonalInsightKind.stepsMood => (
          Icons.directions_walk_rounded,
          SectionColors.activity(brightness),
          l10n.tf('insight_steps_mood_title', {
            'steps': UnitConverter.formatStepsCount(
              insight.thresholdInt ?? 8000,
            ),
          }),
          l10n.tf('insight_compare_pair', {
            'a': valA,
            'na': nA,
            'b': valB,
            'nb': nB,
          }),
        ),
      PersonalInsightKind.sleepMood => (
          Icons.bedtime_rounded,
          SectionColors.sleep(brightness),
          l10n.tf('insight_sleep_mood_title', {
            'dur': UnitConverter.formatSleepDuration(
              insight.thresholdInt ?? 480,
            ),
          }),
          l10n.tf('insight_compare_pair', {
            'a': valA,
            'na': nA,
            'b': valB,
            'nb': nB,
          }),
        ),
      PersonalInsightKind.lateCaffeineSleep => (
          Icons.coffee_rounded,
          SectionColors.food(brightness),
          l10n.tf('insight_caff_sleep_title', {
            'hour': '${insight.thresholdInt ?? 15}:00',
          }),
          l10n.tf('insight_compare_pair', {
            'a': valA,
            'na': nA,
            'b': valB,
            'nb': nB,
          }),
        ),
      PersonalInsightKind.screenTimeSleep => (
          Icons.phone_android_rounded,
          SectionColors.sleep(brightness),
          l10n.tf('insight_st_sleep_title', {
            'dur': UnitConverter.formatSleepDuration(
              insight.thresholdInt ?? 180,
            ),
          }),
          l10n.tf('insight_compare_pair', {
            'a': valA,
            'na': nA,
            'b': valB,
            'nb': nB,
          }),
        ),
      PersonalInsightKind.activityMood => (
          Icons.fitness_center_rounded,
          SectionColors.activity(brightness),
          l10n.t('insight_activity_mood_title'),
          l10n.tf('insight_compare_pair', {
            'a': valA,
            'na': nA,
            'b': valB,
            'nb': nB,
          }),
        ),
      PersonalInsightKind.hydrationMood => (
          Icons.water_drop_rounded,
          SectionColors.hydration(brightness),
          l10n.tf('insight_hydro_mood_title', {
            'amount': UnitConverter.formatHydration(
              insight.thresholdInt ?? 2000,
              prefs.hydrationUnit,
            ),
          }),
          l10n.tf('insight_compare_pair', {
            'a': valA,
            'na': nA,
            'b': valB,
            'nb': nB,
          }),
        ),
      PersonalInsightKind.breathingPulse => (
          Icons.air_rounded,
          SectionColors.hydration(brightness),
          l10n.t('insight_breathing_pulse_title'),
          l10n.tf('insight_compare_pair', {
            'a': valA,
            'na': nA,
            'b': valB,
            'nb': nB,
          }),
        ),
      PersonalInsightKind.tagMood => (
          Icons.sell_outlined,
          SectionColors.mood(brightness),
          l10n.tf('insight_tag_mood_title', {
            'tag': '#${insight.tagName ?? ''}',
          }),
          l10n.tf('insight_compare_pair', {
            'a': valA,
            'na': nA,
            'b': valB,
            'nb': nB,
          }),
        ),
      PersonalInsightKind.tagSleep => (
          Icons.sell_outlined,
          SectionColors.sleep(brightness),
          l10n.tf('insight_tag_sleep_title', {
            'tag': '#${insight.tagName ?? ''}',
          }),
          l10n.tf('insight_compare_pair', {
            'a': valA,
            'na': nA,
            'b': valB,
            'nb': nB,
          }),
        ),
    };
  }
}
