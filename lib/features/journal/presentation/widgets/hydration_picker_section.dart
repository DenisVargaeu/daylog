import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/section_colors.dart';
import '../../../../core/utils/unit_converter.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/models/user_preferences.dart';
import '../../../../shared/widgets/expressive_section.dart';
import '../../../../shared/widgets/expressive_wavy_slider.dart';

/// Expressive optional hydration editor matching [SleepSectionEditor] with a
/// smooth slider, fine `-` / `+` buttons, quick preset/increment chips, and
/// tap-to-type exact value entry.
class HydrationSectionEditor extends StatelessWidget {
  const HydrationSectionEditor({
    super.key,
    required this.hydrationMl,
    required this.unit,
    required this.onHydrationChanged,
  });

  final int? hydrationMl;
  final HydrationUnit unit;
  final ValueChanged<int?> onHydrationChanged;

  void _adjustMl(int deltaMl) {
    HapticFeedback.selectionClick();
    final current = hydrationMl ?? 0;
    final next = (current + deltaMl).clamp(0, DaylogValidators.maxHydrationMl);
    onHydrationChanged(next > 0 ? next : null);
  }

  void _setMl(int ml) {
    HapticFeedback.selectionClick();
    final clamped = ml.clamp(0, DaylogValidators.maxHydrationMl);
    onHydrationChanged(clamped > 0 ? clamped : null);
  }

  Future<void> _promptExactValue(BuildContext context) async {
    final l10n = context.l10n;
    final initialDisplay = (hydrationMl != null && hydrationMl! > 0)
        ? UnitConverter.hydrationFromMl(hydrationMl!, unit)
        : null;
    final initialText = initialDisplay == null
        ? ''
        : (unit == HydrationUnit.ml
            ? initialDisplay.round().toString()
            : initialDisplay.toStringAsFixed(1));

    final result = await showDialog<int?>(
      context: context,
      builder: (ctx) => _ExactHydrationDialog(
        title: l10n.t('journal_section_hydration'),
        labelText: l10n.t('journal_custom_water'),
        unit: unit,
        initialText: initialText,
      ),
    );

    if (result != null) {
      _setMl(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final waterTone = SectionColors.hydration(theme.brightness);
    final hasValue = hydrationMl != null && hydrationMl! > 0;

    final isMetric = unit == HydrationUnit.ml;
    final currentMl = hydrationMl ?? 0;

    // Smooth slider bounds in the user's preferred display unit.
    final double sliderMax;
    final double sliderValue;
    final int sliderDivisions;
    if (isMetric) {
      final dynamicMax = currentMl <= 4000
          ? 4000
          : math.min(
              DaylogValidators.maxHydrationMl,
              ((currentMl / 500).ceil() * 500),
            );
      sliderMax = dynamicMax.toDouble();
      sliderValue = currentMl.clamp(0, dynamicMax).toDouble();
      sliderDivisions = dynamicMax ~/ 50;
    } else {
      final currentOz = UnitConverter.hydrationFromMl(currentMl, unit);
      final dynamicMaxOz = currentOz <= 136
          ? 136.0
          : math.min(
              UnitConverter.hydrationFromMl(
                DaylogValidators.maxHydrationMl,
                unit,
              ).ceilToDouble(),
              ((currentOz / 16).ceil() * 16).toDouble(),
            );
      sliderMax = dynamicMaxOz;
      sliderValue = currentOz.clamp(0.0, dynamicMaxOz);
      sliderDivisions = math.max(1, (dynamicMaxOz / 2).round());
    }

    final formattedValue =
        hasValue ? UnitConverter.formatHydration(currentMl, unit) : null;

    return ExpressiveSurface(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressiveIconBadge(
                icon: Icons.water_drop_rounded,
                backgroundColor: waterTone.container,
                foregroundColor: waterTone.onContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.t('journal_section_hydration'),
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      formattedValue ?? l10n.t('common_optional'),
                      style: AppTypography.tabular(
                        theme.textTheme.bodySmall?.copyWith(
                          color: hasValue
                              ? waterTone.accent
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (hasValue)
                TextButton(
                  onPressed: () => onHydrationChanged(null),
                  child: Text(l10n.t('common_clear')),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (!hasValue) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.t('journal_water_not_logged'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    backgroundColor: waterTone.container,
                    foregroundColor: waterTone.onContainer,
                  ),
                  onPressed: () => _setMl(isMetric ? 1500 : 1420),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(l10n.t('journal_log_water')),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _QuickHydrationChips(
              unit: unit,
              tone: waterTone,
              currentMl: 0,
              onAddMl: _adjustMl,
              onSetMl: _setMl,
            ),
          ] else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton.filledTonal(
                  style: IconButton.styleFrom(
                    backgroundColor: waterTone.container,
                    foregroundColor: waterTone.onContainer,
                  ),
                  onPressed: () => _adjustMl(isMetric ? -50 : -59),
                  tooltip: isMetric ? '-50 ml' : '-2 fl oz',
                  icon: const Icon(Icons.remove_rounded),
                ),
                InkWell(
                  onTap: () => _promptExactValue(context),
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    child: Column(
                      children: [
                        Text(
                          formattedValue!,
                          style: AppTypography.tabular(
                            theme.textTheme.displaySmall?.copyWith(
                              color: waterTone.accent,
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.t('journal_tap_exact_value'),
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.edit_outlined,
                              size: 13,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  style: IconButton.styleFrom(
                    backgroundColor: waterTone.container,
                    foregroundColor: waterTone.onContainer,
                  ),
                  onPressed: () => _adjustMl(isMetric ? 50 : 59),
                  tooltip: isMetric ? '+50 ml' : '+2 fl oz',
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ExpressiveWavySlider(
              value: sliderValue,
              min: 0,
              max: sliderMax,
              divisions: sliderDivisions,
              activeColor: waterTone.accent,
              label: formattedValue,
              onChanged: (v) {
                if (isMetric) {
                  final ml = (v / 50).round() * 50;
                  onHydrationChanged(ml > 0 ? ml : null);
                } else {
                  final oz = (v / 2).round() * 2.0;
                  final ml = UnitConverter.hydrationToMl(oz, unit);
                  onHydrationChanged(ml > 0 ? ml : null);
                }
              },
            ),
            _QuickHydrationChips(
              unit: unit,
              tone: waterTone,
              currentMl: currentMl,
              onAddMl: _adjustMl,
              onSetMl: _setMl,
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickHydrationChips extends StatelessWidget {
  const _QuickHydrationChips({
    required this.unit,
    required this.tone,
    required this.currentMl,
    required this.onAddMl,
    required this.onSetMl,
  });

  final HydrationUnit unit;
  final CategoryTone tone;
  final int currentMl;
  final ValueChanged<int> onAddMl;
  final ValueChanged<int> onSetMl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isMetric = unit == HydrationUnit.ml;

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: isMetric
          ? [
              ActionChip(
                backgroundColor: tone.container,
                side: BorderSide.none,
                avatar: Icon(
                  Icons.add_rounded,
                  size: 16,
                  color: tone.onContainer,
                ),
                labelStyle: theme.textTheme.labelLarge?.copyWith(
                  color: tone.onContainer,
                ),
                label: const Text('250 ml'),
                onPressed: () => onAddMl(250),
              ),
              ActionChip(
                backgroundColor: tone.container,
                side: BorderSide.none,
                avatar: Icon(
                  Icons.add_rounded,
                  size: 16,
                  color: tone.onContainer,
                ),
                labelStyle: theme.textTheme.labelLarge?.copyWith(
                  color: tone.onContainer,
                ),
                label: const Text('500 ml'),
                onPressed: () => onAddMl(500),
              ),
              for (final presetMl in const [1500, 2000, 2500])
                ChoiceChip(
                  selected: currentMl == presetMl,
                  showCheckmark: false,
                  selectedColor: tone.container,
                  labelStyle: theme.textTheme.labelLarge?.copyWith(
                    color: currentMl == presetMl
                        ? tone.onContainer
                        : scheme.onSurface,
                  ),
                  label: Text(UnitConverter.formatHydration(presetMl, unit)),
                  onSelected: (_) => onSetMl(presetMl),
                ),
            ]
          : [
              ActionChip(
                backgroundColor: tone.container,
                side: BorderSide.none,
                avatar: Icon(
                  Icons.add_rounded,
                  size: 16,
                  color: tone.onContainer,
                ),
                labelStyle: theme.textTheme.labelLarge?.copyWith(
                  color: tone.onContainer,
                ),
                label: const Text('8 fl oz'),
                onPressed: () => onAddMl(237),
              ),
              ActionChip(
                backgroundColor: tone.container,
                side: BorderSide.none,
                avatar: Icon(
                  Icons.add_rounded,
                  size: 16,
                  color: tone.onContainer,
                ),
                labelStyle: theme.textTheme.labelLarge?.copyWith(
                  color: tone.onContainer,
                ),
                label: const Text('16 fl oz'),
                onPressed: () => onAddMl(473),
              ),
              for (final presetOz in const [48.0, 64.0, 80.0])
                Builder(
                  builder: (context) {
                    final presetMl =
                        UnitConverter.hydrationToMl(presetOz, unit);
                    final isSelected = (currentMl - presetMl).abs() <= 15;
                    return ChoiceChip(
                      selected: isSelected,
                      showCheckmark: false,
                      selectedColor: tone.container,
                      labelStyle: theme.textTheme.labelLarge?.copyWith(
                        color: isSelected ? tone.onContainer : scheme.onSurface,
                      ),
                      label: Text('${presetOz.toInt()} fl oz'),
                      onSelected: (_) => onSetMl(presetMl),
                    );
                  },
                ),
            ],
    );
  }
}

class _ExactHydrationDialog extends StatefulWidget {
  const _ExactHydrationDialog({
    required this.title,
    required this.labelText,
    required this.unit,
    required this.initialText,
  });

  final String title;
  final String labelText;
  final HydrationUnit unit;
  final String initialText;

  @override
  State<_ExactHydrationDialog> createState() => _ExactHydrationDialogState();
}

class _ExactHydrationDialogState extends State<_ExactHydrationDialog> {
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
      Navigator.of(context).pop(0);
      return;
    }
    final parsed = double.parse(raw);
    Navigator.of(context).pop(UnitConverter.hydrationToMl(parsed, widget.unit));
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
            labelText: widget.labelText,
            suffixText: widget.unit.symbol,
            hintText: widget.unit == HydrationUnit.ml ? '2000' : '64',
          ),
          validator: (v) =>
              DaylogValidators.validateHydrationInput(v, widget.unit),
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
