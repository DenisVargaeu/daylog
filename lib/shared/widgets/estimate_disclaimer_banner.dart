import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/section_colors.dart';

/// Neutral, clearly visible non-medical notice displayed alongside all calorie
/// intake and activity burn estimates.
class EstimateDisclaimerBanner extends StatelessWidget {
  const EstimateDisclaimerBanner({
    super.key,
    this.compact = false,
    this.text,
  });

  final bool compact;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bodyText = text ?? context.l10n.t('disclaimer_default');

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 14,
        vertical: compact ? 10 : 12,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppShapes.inputRadius),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: compact ? 16 : 18,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              bodyText,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Neutral 3-column summary showing estimated calories logged from food/snacks,
/// estimated calories burned through physical activity, and the rough net
/// difference (`intake - burn`), accompanied by a clear non-medical disclaimer.
class DailyEnergyEstimateCard extends StatelessWidget {
  const DailyEnergyEstimateCard({
    super.key,
    required this.intakeKcal,
    required this.burnedKcal,
    this.showDisclaimer = true,
  });

  final int intakeKcal;
  final int burnedKcal;
  final bool showDisclaimer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final foodTone = SectionColors.food(brightness);
    final activityTone = SectionColors.activity(brightness);
    final energyTone = SectionColors.energy(brightness);
    final netKcal = intakeKcal - burnedKcal;
    final netPrefix = netKcal > 0 ? '+' : '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppShapes.containerRadius),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.32),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: energyTone.container,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.balance_rounded,
                  size: 18,
                  color: energyTone.onContainer,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.t('energy_card_title'),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                    Text(
                      '${context.l10n.t('energy_intake')} / ${context.l10n.t('energy_burned')}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _EnergyStatTile(
                  icon: Icons.restaurant_rounded,
                  label: context.l10n.t('energy_intake'),
                  value: '~$intakeKcal',
                  unit: 'kcal',
                  backgroundColor: foodTone.container.withValues(alpha: 0.65),
                  accentColor: foodTone.onContainer,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _EnergyStatTile(
                  icon: Icons.local_fire_department_outlined,
                  label: context.l10n.t('energy_burned'),
                  value: '~$burnedKcal',
                  unit: 'kcal',
                  backgroundColor:
                      activityTone.container.withValues(alpha: 0.65),
                  accentColor: activityTone.onContainer,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _EnergyStatTile(
                  icon: Icons.swap_vert_rounded,
                  label: context.l10n.t('energy_est_net'),
                  value: '$netPrefix$netKcal',
                  unit: 'kcal',
                  backgroundColor: scheme.surfaceContainerHigh,
                  accentColor: scheme.onSurface,
                ),
              ),
            ],
          ),
          if (showDisclaimer) ...[
            const SizedBox(height: 12),
            const EstimateDisclaimerBanner(compact: true),
          ],
        ],
      ),
    );
  }
}

class _EnergyStatTile extends StatelessWidget {
  const _EnergyStatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.backgroundColor,
    required this.accentColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final Color backgroundColor;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: accentColor),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: accentColor.withValues(alpha: 0.85),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.tabular(
              theme.textTheme.titleMedium?.copyWith(color: accentColor),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            unit,
            style: theme.textTheme.labelSmall?.copyWith(
              color: accentColor.withValues(alpha: 0.78),
            ),
          ),
        ],
      ),
    );
  }
}
