import 'package:flutter/material.dart';

import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_typography.dart';

/// Neutral, clearly visible non-medical notice displayed alongside all calorie
/// intake and activity burn estimates.
class EstimateDisclaimerBanner extends StatelessWidget {
  const EstimateDisclaimerBanner({
    super.key,
    this.compact = false,
    this.text =
        'Not medical or nutritional advice. Calorie intake and exercise burn numbers are rough estimates only and are never exact.',
  });

  final bool compact;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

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
              text,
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
    final netKcal = intakeKcal - burnedKcal;
    final netPrefix = netKcal > 0 ? '+' : '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppShapes.inputRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.balance_rounded,
                size: 16,
                color: scheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'Daily energy estimate (approx.)',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _EnergyStatColumn(
                    label: 'Intake',
                    value: '~$intakeKcal',
                    unit: 'kcal',
                  ),
                ),
                VerticalDivider(
                  width: 16,
                  color: scheme.outlineVariant.withValues(alpha: 0.5),
                ),
                Expanded(
                  child: _EnergyStatColumn(
                    label: 'Activity burn',
                    value: '~$burnedKcal',
                    unit: 'kcal',
                  ),
                ),
                VerticalDivider(
                  width: 16,
                  color: scheme.outlineVariant.withValues(alpha: 0.5),
                ),
                Expanded(
                  child: _EnergyStatColumn(
                    label: 'Est. net',
                    value: '$netPrefix$netKcal',
                    unit: 'kcal',
                  ),
                ),
              ],
            ),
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

class _EnergyStatColumn extends StatelessWidget {
  const _EnergyStatColumn({
    required this.label,
    required this.value,
    required this.unit,
  });

  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.tabular(
            theme.textTheme.titleMedium?.copyWith(color: scheme.onSurface),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          unit,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
