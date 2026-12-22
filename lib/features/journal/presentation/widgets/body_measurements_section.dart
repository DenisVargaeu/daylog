import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/motion/daylog_motion.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/section_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/unit_converter.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/models/user_preferences.dart';
import '../../../../shared/widgets/daylog_motion_widgets.dart';
import '../../../../shared/widgets/expressive_section.dart';
import '../../../../shared/widgets/expressive_wavy_slider.dart';

/// Expressive optional Body Measurements (weight & height) editor with
/// Sleep-style interactive sliders.
///
/// When weight or height hasn't been logged for the selected day yet, each
/// slider automatically rests at the value recorded on the most recent previous
/// day (without inventing a record until the user slides, taps `-`/`+`, or
/// confirms it with 1 tap).
class BodyMeasurementsSectionEditor extends StatelessWidget {
  const BodyMeasurementsSectionEditor({
    super.key,
    required this.expanded,
    required this.onToggleExpanded,
    required this.weightKg,
    required this.heightCm,
    required this.previousWeight,
    required this.previousHeight,
    required this.weightUnit,
    required this.heightUnit,
    required this.onWeightChanged,
    required this.onHeightChanged,
  });

  final bool expanded;
  final VoidCallback onToggleExpanded;
  final double? weightKg;
  final double? heightCm;
  final ({double weightKg, String dateKey})? previousWeight;
  final ({double heightCm, String dateKey})? previousHeight;
  final WeightUnit weightUnit;
  final HeightUnit heightUnit;
  final ValueChanged<double?> onWeightChanged;
  final ValueChanged<double?> onHeightChanged;

  static const double _fallbackWeightKg = 70.0;
  static const double _fallbackHeightCm = 170.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final bodyTone = SectionColors.body(theme.brightness);

    final bmi = UnitConverter.calculateBmi(
      weightKg: weightKg,
      heightCm: heightCm,
    );

    final loggedParts = <String>[
      if (weightKg != null) UnitConverter.formatWeight(weightKg!, weightUnit),
      if (heightCm != null) UnitConverter.formatHeight(heightCm!, heightUnit),
      if (bmi != null) 'BMI ${UnitConverter.formatBmi(bmi)}',
    ];
    final prevParts = <String>[
      if (previousWeight != null)
        UnitConverter.formatWeight(previousWeight!.weightKg, weightUnit),
      if (previousHeight != null)
        UnitConverter.formatHeight(previousHeight!.heightCm, heightUnit),
    ];

    final subtitle = loggedParts.isNotEmpty
        ? loggedParts.join(' · ')
        : prevParts.isNotEmpty
            ? l10n.tf('journal_body_last_summary', {
                'summary': prevParts.join(' · '),
              })
            : l10n.t('journal_body_optional');

    return ExpressiveSurface(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onToggleExpanded,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  ExpressiveIconBadge(
                    icon: Icons.straighten_rounded,
                    backgroundColor: bodyTone.container,
                    foregroundColor: bodyTone.onContainer,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.t('journal_section_body'),
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          subtitle,
                          style: AppTypography.tabular(
                            theme.textTheme.bodySmall?.copyWith(
                              color: loggedParts.isNotEmpty
                                  ? bodyTone.accent
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState:
                expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _WeightSliderBlock(
                    weightKg: weightKg,
                    previousWeight: previousWeight,
                    defaultWeightKg:
                        previousWeight?.weightKg ?? _fallbackWeightKg,
                    unit: weightUnit,
                    tone: bodyTone,
                    onChanged: onWeightChanged,
                  ),
                  const SizedBox(height: 16),
                  Divider(
                    height: 1,
                    color: scheme.outlineVariant.withValues(alpha: 0.45),
                  ),
                  const SizedBox(height: 16),
                  _HeightSliderBlock(
                    heightCm: heightCm,
                    previousHeight: previousHeight,
                    defaultHeightCm:
                        previousHeight?.heightCm ?? _fallbackHeightCm,
                    unit: heightUnit,
                    tone: bodyTone,
                    onChanged: onHeightChanged,
                  ),
                  AnimatedSize(
                    duration: DaylogMotion.resolveDuration(
                      context,
                      DaylogMotion.medium,
                    ),
                    curve: DaylogMotion.emphasizedDecelerate,
                    alignment: Alignment.topCenter,
                    child: bmi != null
                        ? Column(
                            children: [
                              const SizedBox(height: 16),
                              Divider(
                                height: 1,
                                color: scheme.outlineVariant
                                    .withValues(alpha: 0.45),
                              ),
                              const SizedBox(height: 14),
                              _BmiInfoBlock(
                                bmi: bmi,
                                tone: bodyTone,
                              ),
                            ],
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BmiInfoBlock extends StatelessWidget {
  const _BmiInfoBlock({
    required this.bmi,
    required this.tone,
  });

  final double bmi;
  final CategoryTone tone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final category = UnitConverter.adultBmiCategory(bmi);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressiveIconBadge(
                icon: Icons.calculate_outlined,
                backgroundColor: tone.container,
                foregroundColor: tone.onContainer,
                size: 32,
                iconSize: 17,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.t('bmi_title'),
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      l10n.t('bmi_formula_label'),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              DaylogAnimatedNumber(
                value: bmi,
                duration: DaylogMotion.standard,
                builder: (context, animatedBmi) => Text(
                  '${UnitConverter.formatBmi(animatedBmi)} kg/m²',
                  style: AppTypography.tabular(
                    theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: tone.accent,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DaylogAnimatedBmiBar(bmi: bmi, accentColor: tone.accent),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AnimatedSwitcher(
                duration: DaylogMotion.resolveDuration(
                  context,
                  DaylogMotion.standard,
                ),
                child: Container(
                  key: ValueKey(category),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: tone.container,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${l10n.adultBmiCategoryLabel(category)} (${category.rangeLabel})',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: tone.onContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Text(
                l10n.t('bmi_adults_only_badge'),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 16,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.t('bmi_disclaimer'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeightSliderBlock extends StatelessWidget {
  const _WeightSliderBlock({
    required this.weightKg,
    required this.previousWeight,
    required this.defaultWeightKg,
    required this.unit,
    required this.tone,
    required this.onChanged,
  });

  final double? weightKg;
  final ({double weightKg, String dateKey})? previousWeight;
  final double defaultWeightKg;
  final WeightUnit unit;
  final CategoryTone tone;
  final ValueChanged<double?> onChanged;

  double _roundKg(double kg) => double.parse(kg
      .clamp(DaylogValidators.minWeightKg, DaylogValidators.maxWeightKg)
      .toStringAsFixed(2));

  void _stepDisplay(double deltaDisplay) {
    HapticFeedback.selectionClick();
    final baseKg = weightKg ?? defaultWeightKg;
    final currentDisplay = UnitConverter.weightFromKg(baseKg, unit);
    final nextDisplay = currentDisplay + deltaDisplay;
    final nextKg = UnitConverter.weightToKg(nextDisplay, unit);
    onChanged(_roundKg(nextKg));
  }

  Future<void> _promptExactWeight(BuildContext context) async {
    final l10n = context.l10n;
    final seedKg = weightKg ?? defaultWeightKg;
    final initialText =
        UnitConverter.weightFromKg(seedKg, unit).toStringAsFixed(1);

    final result = await showDialog<double?>(
      context: context,
      builder: (ctx) => _ExactWeightDialog(
        title: '${l10n.t('unit_weight')} (${unit.symbol})',
        unit: unit,
        initialText: initialText,
      ),
    );

    if (result == null) return;
    if (result < 0) {
      onChanged(null);
    } else {
      onChanged(_roundKg(result));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final isLogged = weightKg != null;
    final effectiveKg = weightKg ?? defaultWeightKg;
    final isKg = unit == WeightUnit.kg;

    final displayVal = UnitConverter.weightFromKg(effectiveKg, unit);
    final double sliderMin;
    final double sliderMax;
    if (isKg) {
      sliderMin = math.min(30.0, (effectiveKg - 10).floorToDouble()).clamp(
            DaylogValidators.minWeightKg,
            30.0,
          );
      sliderMax = math.max(180.0, (effectiveKg + 20).ceilToDouble()).clamp(
            180.0,
            DaylogValidators.maxWeightKg,
          );
    } else {
      final minLb = UnitConverter.weightFromKg(
        DaylogValidators.minWeightKg,
        unit,
      );
      final maxLb = UnitConverter.weightFromKg(
        DaylogValidators.maxWeightKg,
        unit,
      );
      sliderMin = math.min(66.0, (displayVal - 20).floorToDouble()).clamp(
            minLb,
            66.0,
          );
      sliderMax = math.max(400.0, (displayVal + 40).ceilToDouble()).clamp(
            400.0,
            maxLb,
          );
    }
    final sliderValue = displayVal.clamp(sliderMin, sliderMax);
    final formattedValue = UnitConverter.formatWeight(effectiveKg, unit);

    final prevHint = previousWeight != null
        ? l10n.tf('journal_body_previous_value', {
            'value': UnitConverter.formatWeight(previousWeight!.weightKg, unit),
            'date': DaylogDateUtils.formatShortDate(
              DaylogDateUtils.parseDateKey(previousWeight!.dateKey),
              locale: l10n.languageCode,
            ),
          })
        : l10n.t('journal_slider_hint_optional');

    final activeColor =
        isLogged ? tone.accent : tone.accent.withValues(alpha: 0.55);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.monitor_weight_outlined, size: 18, color: tone.accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${l10n.t('unit_weight')} (${unit.symbol})',
                style: theme.textTheme.titleSmall,
              ),
            ),
            if (isLogged)
              TextButton(
                onPressed: () => onChanged(null),
                child: Text(l10n.t('common_clear')),
              )
            else
              FilledButton.tonal(
                style: FilledButton.styleFrom(
                  backgroundColor: tone.container,
                  foregroundColor: tone.onContainer,
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onChanged(_roundKg(effectiveKg));
                },
                child: Text(
                  l10n.tf('journal_use_value', {'value': formattedValue}),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton.filledTonal(
              style: IconButton.styleFrom(
                backgroundColor: tone.container,
                foregroundColor: tone.onContainer,
              ),
              onPressed: () => _stepDisplay(isKg ? -0.1 : -0.5),
              tooltip: isKg ? '-0.1 kg' : '-0.5 lb',
              icon: const Icon(Icons.remove_rounded),
            ),
            InkWell(
              onTap: () => _promptExactWeight(context),
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                child: Column(
                  children: [
                    Text(
                      formattedValue,
                      style: AppTypography.tabular(
                        theme.textTheme.displaySmall?.copyWith(
                          color:
                              isLogged ? tone.accent : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Text(
                      isLogged ? l10n.t('journal_tap_exact_value') : prevHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            IconButton.filledTonal(
              style: IconButton.styleFrom(
                backgroundColor: tone.container,
                foregroundColor: tone.onContainer,
              ),
              onPressed: () => _stepDisplay(isKg ? 0.1 : 0.5),
              tooltip: isKg ? '+0.1 kg' : '+0.5 lb',
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ExpressiveWavySlider(
          value: sliderValue,
          min: sliderMin,
          max: sliderMax,
          activeColor: activeColor,
          label: formattedValue,
          onChanged: (v) {
            // Snap cleanly to 0.1 display units (kg or lb) for pleasant precision.
            final snappedDisplay = (v * 10).round() / 10.0;
            final nextKg = UnitConverter.weightToKg(snappedDisplay, unit);
            onChanged(_roundKg(nextKg));
          },
        ),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final delta in isKg
                ? const [-1.0, -0.5, 0.5, 1.0]
                : const [-2.0, -1.0, 1.0, 2.0])
              ActionChip(
                visualDensity: VisualDensity.compact,
                label: Text(
                  '${delta > 0 ? '+' : ''}${delta % 1 == 0 ? delta.toInt() : delta} ${unit.symbol}',
                ),
                onPressed: () => _stepDisplay(delta),
              ),
          ],
        ),
      ],
    );
  }
}

class _HeightSliderBlock extends StatelessWidget {
  const _HeightSliderBlock({
    required this.heightCm,
    required this.previousHeight,
    required this.defaultHeightCm,
    required this.unit,
    required this.tone,
    required this.onChanged,
  });

  final double? heightCm;
  final ({double heightCm, String dateKey})? previousHeight;
  final double defaultHeightCm;
  final HeightUnit unit;
  final CategoryTone tone;
  final ValueChanged<double?> onChanged;

  double _roundCm(double cm) => double.parse(
        cm
            .clamp(DaylogValidators.minHeightCm, DaylogValidators.maxHeightCm)
            .toStringAsFixed(1),
      );

  void _stepCm(double deltaCm) {
    HapticFeedback.selectionClick();
    final baseCm = heightCm ?? defaultHeightCm;
    onChanged(_roundCm(baseCm + deltaCm));
  }

  Future<void> _promptExactHeight(BuildContext context) async {
    final l10n = context.l10n;
    final seedCm = heightCm ?? defaultHeightCm;

    if (unit == HeightUnit.cm) {
      final initialText = seedCm % 1 == 0
          ? seedCm.toInt().toString()
          : seedCm.toStringAsFixed(1);
      final result = await showDialog<double?>(
        context: context,
        builder: (ctx) => _ExactHeightCmDialog(
          title: '${l10n.t('unit_height')} (cm)',
          initialText: initialText,
        ),
      );
      if (result == null) return;
      onChanged(result < 0 ? null : _roundCm(result));
      return;
    }

    final fi = UnitConverter.cmToFeetInches(seedCm);
    final result = await showDialog<double?>(
      context: context,
      builder: (ctx) => _ExactHeightFeetInchesDialog(
        title: '${l10n.t('unit_height')} (${unit.symbol})',
        initialFeet: fi.feet.toString(),
        initialInches: fi.inches % 1 == 0
            ? fi.inches.toInt().toString()
            : fi.inches.toStringAsFixed(1),
      ),
    );
    if (result == null) return;
    onChanged(result < 0 ? null : _roundCm(result));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final isLogged = heightCm != null;
    final effectiveCm = heightCm ?? defaultHeightCm;
    final isCm = unit == HeightUnit.cm;

    final sliderMin = math
        .min(100.0, (effectiveCm - 15).floorToDouble())
        .clamp(DaylogValidators.minHeightCm, 100.0);
    final sliderMax = math
        .max(230.0, (effectiveCm + 15).ceilToDouble())
        .clamp(230.0, DaylogValidators.maxHeightCm);
    final sliderValue = effectiveCm.clamp(sliderMin, sliderMax);
    final formattedValue = UnitConverter.formatHeight(effectiveCm, unit);

    final prevHint = previousHeight != null
        ? l10n.tf('journal_body_previous_value', {
            'value': UnitConverter.formatHeight(previousHeight!.heightCm, unit),
            'date': DaylogDateUtils.formatShortDate(
              DaylogDateUtils.parseDateKey(previousHeight!.dateKey),
              locale: l10n.languageCode,
            ),
          })
        : l10n.t('journal_slider_hint_optional');

    final activeColor =
        isLogged ? tone.accent : tone.accent.withValues(alpha: 0.55);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.height_rounded, size: 18, color: tone.accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${l10n.t('unit_height')} (${unit.symbol})',
                style: theme.textTheme.titleSmall,
              ),
            ),
            if (isLogged)
              TextButton(
                onPressed: () => onChanged(null),
                child: Text(l10n.t('common_clear')),
              )
            else
              FilledButton.tonal(
                style: FilledButton.styleFrom(
                  backgroundColor: tone.container,
                  foregroundColor: tone.onContainer,
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onChanged(_roundCm(effectiveCm));
                },
                child: Text(
                  l10n.tf('journal_use_value', {'value': formattedValue}),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton.filledTonal(
              style: IconButton.styleFrom(
                backgroundColor: tone.container,
                foregroundColor: tone.onContainer,
              ),
              onPressed: () => _stepCm(isCm ? -1.0 : -2.54),
              tooltip: isCm ? '-1 cm' : '-1 in',
              icon: const Icon(Icons.remove_rounded),
            ),
            InkWell(
              onTap: () => _promptExactHeight(context),
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                child: Column(
                  children: [
                    Text(
                      formattedValue,
                      style: AppTypography.tabular(
                        theme.textTheme.displaySmall?.copyWith(
                          color:
                              isLogged ? tone.accent : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Text(
                      isLogged ? l10n.t('journal_tap_exact_value') : prevHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            IconButton.filledTonal(
              style: IconButton.styleFrom(
                backgroundColor: tone.container,
                foregroundColor: tone.onContainer,
              ),
              onPressed: () => _stepCm(isCm ? 1.0 : 2.54),
              tooltip: isCm ? '+1 cm' : '+1 in',
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ExpressiveWavySlider(
          value: sliderValue,
          min: sliderMin,
          max: sliderMax,
          activeColor: activeColor,
          label: formattedValue,
          onChanged: (v) {
            if (isCm) {
              onChanged(_roundCm(v.roundToDouble()));
            } else {
              // Snap smoothly to nearest half-inch in imperial mode.
              final totalInches = (v / 2.54 * 2).round() / 2.0;
              onChanged(_roundCm(totalInches * 2.54));
            }
          },
        ),
      ],
    );
  }
}

class _ExactWeightDialog extends StatefulWidget {
  const _ExactWeightDialog({
    required this.title,
    required this.unit,
    required this.initialText,
  });

  final String title;
  final WeightUnit unit;
  final String initialText;

  @override
  State<_ExactWeightDialog> createState() => _ExactWeightDialogState();
}

class _ExactWeightDialogState extends State<_ExactWeightDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final raw = _controller.text.trim().replaceAll(',', '.');
    if (raw.isEmpty) {
      Navigator.of(context).pop(-1.0);
      return;
    }
    final parsed = double.parse(raw);
    Navigator.of(context).pop(UnitConverter.weightToKg(parsed, widget.unit));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: widget.title,
            suffixText: widget.unit.symbol,
          ),
          validator: (v) =>
              DaylogValidators.validateWeightInput(v, widget.unit),
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.t('common_cancel')),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(l10n.t('common_save')),
        ),
      ],
    );
  }
}

class _ExactHeightCmDialog extends StatefulWidget {
  const _ExactHeightCmDialog({
    required this.title,
    required this.initialText,
  });

  final String title;
  final String initialText;

  @override
  State<_ExactHeightCmDialog> createState() => _ExactHeightCmDialogState();
}

class _ExactHeightCmDialogState extends State<_ExactHeightCmDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final raw = _controller.text.trim().replaceAll(',', '.');
    Navigator.of(context).pop(raw.isEmpty ? -1.0 : double.parse(raw));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: widget.title,
            suffixText: 'cm',
          ),
          validator: DaylogValidators.validateHeightCmInput,
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.t('common_cancel')),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(l10n.t('common_save')),
        ),
      ],
    );
  }
}

class _ExactHeightFeetInchesDialog extends StatefulWidget {
  const _ExactHeightFeetInchesDialog({
    required this.title,
    required this.initialFeet,
    required this.initialInches,
  });

  final String title;
  final String initialFeet;
  final String initialInches;

  @override
  State<_ExactHeightFeetInchesDialog> createState() =>
      _ExactHeightFeetInchesDialogState();
}

class _ExactHeightFeetInchesDialogState
    extends State<_ExactHeightFeetInchesDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _feetController;
  late final TextEditingController _inchesController;

  @override
  void initState() {
    super.initState();
    _feetController = TextEditingController(text: widget.initialFeet);
    _inchesController = TextEditingController(text: widget.initialInches);
  }

  @override
  void dispose() {
    _feetController.dispose();
    _inchesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final feetRaw = _feetController.text.trim();
    final inchesRaw = _inchesController.text.trim().replaceAll(',', '.');
    if (feetRaw.isEmpty && inchesRaw.isEmpty) {
      Navigator.of(context).pop(-1.0);
      return;
    }
    final feet = int.parse(feetRaw);
    final inches = inchesRaw.isEmpty ? 0.0 : double.parse(inchesRaw);
    Navigator.of(context).pop(UnitConverter.feetInchesToCm(feet, inches));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _feetController,
                autofocus: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'ft',
                  suffixText: 'ft',
                ),
                validator: (_) =>
                    DaylogValidators.validateHeightFeetInchesInput(
                  _feetController.text,
                  _inchesController.text,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _inchesController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'in',
                  suffixText: 'in',
                ),
                onFieldSubmitted: (_) => _submit(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.t('common_cancel')),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(l10n.t('common_save')),
        ),
      ],
    );
  }
}
