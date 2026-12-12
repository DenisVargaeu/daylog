import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_shapes.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/section_colors.dart';
import '../../../../core/utils/unit_converter.dart';
import '../../../../shared/models/sleep_quality.dart';
import '../../../../shared/widgets/expressive_section.dart';

/// Expressive optional sleep duration and sleep quality editor.
class SleepSectionEditor extends StatelessWidget {
  const SleepSectionEditor({
    super.key,
    required this.sleepMinutes,
    required this.sleepQuality,
    required this.onSleepMinutesChanged,
    required this.onSleepQualityChanged,
  });

  final int? sleepMinutes;
  final SleepQuality? sleepQuality;
  final ValueChanged<int?> onSleepMinutesChanged;
  final ValueChanged<SleepQuality?> onSleepQualityChanged;

  void _adjustMinutes(int delta) {
    final current = sleepMinutes ?? 450; // 7h 30m neutral starting point
    final next = (current + delta).clamp(15, 24 * 60);
    onSleepMinutesChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final sleepTone = SectionColors.sleep(theme.brightness);
    final hasDuration = sleepMinutes != null;

    final sleepSummary = hasDuration
        ? (sleepQuality != null
            ? '${UnitConverter.formatSleepDuration(sleepMinutes!)} · ${l10n.sleepQualityLabel(sleepQuality!)}'
            : UnitConverter.formatSleepDuration(sleepMinutes!))
        : (sleepQuality != null
            ? l10n.sleepQualityLabel(sleepQuality!)
            : l10n.t('common_optional'));

    return ExpressiveSurface(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressiveIconBadge(
                icon: Icons.bedtime_rounded,
                backgroundColor: sleepTone.container,
                foregroundColor: sleepTone.onContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.t('journal_section_sleep'),
                        style: theme.textTheme.titleMedium),
                    Text(
                      sleepSummary,
                      style: AppTypography.tabular(
                        theme.textTheme.bodySmall?.copyWith(
                          color: hasDuration || sleepQuality != null
                              ? sleepTone.accent
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (hasDuration)
                TextButton(
                  onPressed: () => onSleepMinutesChanged(null),
                  child: Text(l10n.t('common_clear')),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (!hasDuration)
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.t('journal_sleep_not_logged'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    backgroundColor: sleepTone.container,
                    foregroundColor: sleepTone.onContainer,
                  ),
                  onPressed: () => onSleepMinutesChanged(450),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(l10n.t('journal_log_sleep')),
                ),
              ],
            )
          else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton.filledTonal(
                  style: IconButton.styleFrom(
                    backgroundColor: sleepTone.container,
                    foregroundColor: sleepTone.onContainer,
                  ),
                  onPressed: () => _adjustMinutes(-15),
                  tooltip: 'Decrease by 15 minutes',
                  icon: const Icon(Icons.remove_rounded),
                ),
                Column(
                  children: [
                    Text(
                      UnitConverter.formatSleepDuration(sleepMinutes!),
                      style: AppTypography.tabular(
                        theme.textTheme.displaySmall?.copyWith(
                          color: sleepTone.accent,
                        ),
                      ),
                    ),
                    Text(
                      l10n.t('journal_sleep_duration'),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
                IconButton.filledTonal(
                  style: IconButton.styleFrom(
                    backgroundColor: sleepTone.container,
                    foregroundColor: sleepTone.onContainer,
                  ),
                  onPressed: () => _adjustMinutes(15),
                  tooltip: 'Increase by 15 minutes',
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 8,
                activeTrackColor: sleepTone.accent,
                thumbColor: sleepTone.accent,
                overlayColor: sleepTone.accent.withValues(alpha: 0.14),
                valueIndicatorColor: sleepTone.accent,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 11),
              ),
              child: Slider(
                value: sleepMinutes!.clamp(60, 14 * 60).toDouble(),
                min: 60,
                max: 14 * 60,
                divisions: (13 * 60) ~/ 15,
                label: UnitConverter.formatSleepDuration(sleepMinutes!),
                onChanged: (v) => onSleepMinutesChanged(v.round()),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final preset in const [360, 420, 450, 480, 540])
                  ChoiceChip(
                    selected: sleepMinutes == preset,
                    showCheckmark: false,
                    selectedColor: sleepTone.container,
                    labelStyle: theme.textTheme.labelLarge?.copyWith(
                      color: sleepMinutes == preset
                          ? sleepTone.onContainer
                          : scheme.onSurface,
                    ),
                    label: Text(UnitConverter.formatSleepDuration(preset)),
                    onSelected: (_) => onSleepMinutesChanged(preset),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          Text(
            '${l10n.t('journal_sleep_quality')} (${l10n.t('common_optional').toLowerCase()})',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < SleepQuality.values.length; i++) ...[
                Expanded(
                  child: _QualityOption(
                    quality: SleepQuality.values[i],
                    selected: sleepQuality == SleepQuality.values[i],
                    onTap: () {
                      final q = SleepQuality.values[i];
                      onSleepQualityChanged(sleepQuality == q ? null : q);
                    },
                  ),
                ),
                if (i < SleepQuality.values.length - 1)
                  const SizedBox(width: 6),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _QualityOption extends StatelessWidget {
  const _QualityOption({
    required this.quality,
    required this.selected,
    required this.onTap,
  });

  final SleepQuality quality;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sleepTone = SectionColors.sleep(theme.brightness);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: selected ? sleepTone.container : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppShapes.chipRadius),
        border:
            selected ? Border.all(color: sleepTone.accent, width: 1.5) : null,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppShapes.chipRadius),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                quality.icon,
                size: 20,
                color:
                    selected ? sleepTone.onContainer : scheme.onSurfaceVariant,
              ),
              const SizedBox(height: 4),
              Text(
                context.l10n.sleepQualityLabel(quality),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: selected
                      ? sleepTone.onContainer
                      : scheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
