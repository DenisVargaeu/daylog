import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_shapes.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/section_colors.dart';
import '../../../../core/utils/unit_converter.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/models/activity_type.dart';
import '../../../../shared/models/daily_record.dart';
import '../../../../shared/widgets/estimate_disclaimer_banner.dart';
import '../../../settings/data/preferences_repository.dart';
import '../../data/journal_repository.dart';

/// Modal bottom sheet for adding or editing a physical activity session,
/// including an automatic rough calorie burn estimate (optionally scaled by
/// the user's latest logged body weight).
class ActivityEditorSheet extends ConsumerStatefulWidget {
  const ActivityEditorSheet({super.key, this.initial});

  final ActivityItem? initial;

  static Future<ActivityItem?> show(
    BuildContext context, {
    ActivityItem? initial,
  }) {
    return showModalBottomSheet<ActivityItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => ActivityEditorSheet(initial: initial),
    );
  }

  @override
  ConsumerState<ActivityEditorSheet> createState() =>
      _ActivityEditorSheetState();
}

class _ActivityEditorSheetState extends ConsumerState<ActivityEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late ActivityType _type;
  late TextEditingController _durationController;
  late TextEditingController _caloriesController;
  late TextEditingController _noteController;
  ActivityIntensity? _intensity;

  @override
  void initState() {
    super.initState();
    _type = widget.initial?.type ?? ActivityType.walk;
    _durationController = TextEditingController(
      text: widget.initial?.durationMinutes.toString() ?? '30',
    );
    _caloriesController = TextEditingController(
      text: widget.initial?.estimatedCalories?.toString() ?? '',
    );
    _noteController = TextEditingController(text: widget.initial?.note ?? '');
    _intensity = widget.initial?.intensity;
  }

  @override
  void dispose() {
    _durationController.dispose();
    _caloriesController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  double? get _effectiveWeightKg {
    final prefs = ref.read(userPreferencesProvider);
    if (!prefs.useWeightForEstimates) return null;
    return ref.read(latestWeightProvider)?.weightKg;
  }

  int _computeAutoEstimatedCalories(double? weightKg) {
    final duration = int.tryParse(_durationController.text.trim()) ?? 0;
    return _type.estimateCalories(
      duration,
      intensity: _intensity,
      weightKg: weightKg,
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final duration = int.parse(_durationController.text.trim());
    final customCalRaw = _caloriesController.text.trim();
    final estimatedCalories = customCalRaw.isEmpty
        ? _type.estimateCalories(
            duration,
            intensity: _intensity,
            weightKg: _effectiveWeightKg,
          )
        : int.parse(customCalRaw);
    final note = _noteController.text.trim();
    Navigator.of(context).pop(
      ActivityItem(
        id: widget.initial?.id,
        type: _type,
        durationMinutes: duration,
        intensity: _intensity,
        estimatedCalories: estimatedCalories,
        note: note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final prefs = ref.watch(userPreferencesProvider);
    final latestWeight = ref.watch(latestWeightProvider);
    final effectiveWeightKg =
        prefs.useWeightForEstimates ? latestWeight?.weightKg : null;
    final activityTone = SectionColors.activity(theme.brightness);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final autoEstimate = _computeAutoEstimatedCalories(effectiveWeightKg);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.initial == null
                    ? l10n.t('activity_editor_add_title')
                    : l10n.t('activity_editor_edit_title'),
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              Text(l10n.t('activity_editor_type'),
                  style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final type in ActivityType.values)
                    ChoiceChip(
                      selected: _type == type,
                      showCheckmark: false,
                      avatar: Icon(
                        type.icon,
                        size: 18,
                        color: _type == type
                            ? scheme.onSecondaryContainer
                            : scheme.onSurfaceVariant,
                      ),
                      label: Text(l10n.activityTypeLabel(type)),
                      onSelected: (_) => setState(() => _type = type),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text(l10n.t('activity_editor_duration'),
                  style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in const [15, 30, 45, 60, 90])
                    ActionChip(
                      label: Text('$preset min'),
                      onPressed: () {
                        setState(() {
                          _durationController.text = preset.toString();
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _durationController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: l10n.t('activity_editor_duration'),
                  suffixText: 'min',
                ),
                validator: DaylogValidators.validateActivityDuration,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 20),
              Text(l10n.t('activity_editor_effort'),
                  style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  for (final level in ActivityIntensity.values)
                    ChoiceChip(
                      selected: _intensity == level,
                      label: Text(l10n.activityIntensityLabel(level)),
                      onSelected: (selected) {
                        setState(() {
                          _intensity = selected ? level : null;
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: activityTone.container.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(AppShapes.inputRadius),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.local_fire_department_outlined,
                          size: 18,
                          color: activityTone.onContainer,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${l10n.t('energy_burned')}: ~$autoEstimate kcal',
                                style: AppTypography.tabular(
                                  theme.textTheme.titleSmall?.copyWith(
                                    color: activityTone.onContainer,
                                  ),
                                ),
                              ),
                              if (effectiveWeightKg != null)
                                Text(
                                  l10n.tf('weight_adjusted_badge', {
                                    'weight': UnitConverter.formatWeight(
                                      effectiveWeightKg,
                                      prefs.weightUnit,
                                    ),
                                  }),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: activityTone.onContainer
                                        .withValues(alpha: 0.8),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _caloriesController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: l10n.t('activity_editor_est_burn'),
                        hintText: '~$autoEstimate',
                        suffixText: 'kcal',
                      ),
                      validator:
                          DaylogValidators.validateOptionalActivityCalories,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const EstimateDisclaimerBanner(compact: true),
              const SizedBox(height: 16),
              TextFormField(
                controller: _noteController,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 140,
                decoration: InputDecoration(
                  labelText: l10n.t('activity_editor_note'),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.t('common_cancel')),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: _submit,
                      child: Text(
                        widget.initial == null
                            ? l10n.t('common_add')
                            : l10n.t('common_save'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
