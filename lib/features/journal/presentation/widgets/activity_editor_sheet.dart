import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_shapes.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/section_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/models/activity_type.dart';
import '../../../../shared/models/daily_record.dart';
import '../../../../shared/widgets/estimate_disclaimer_banner.dart';

/// Modal bottom sheet for adding or editing a physical activity session,
/// including an automatic rough calorie burn estimate (with optional override).
class ActivityEditorSheet extends StatefulWidget {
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
  State<ActivityEditorSheet> createState() => _ActivityEditorSheetState();
}

class _ActivityEditorSheetState extends State<ActivityEditorSheet> {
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

  int get _autoEstimatedCalories {
    final duration = int.tryParse(_durationController.text.trim()) ?? 0;
    return _type.estimateCalories(duration, intensity: _intensity);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final duration = int.parse(_durationController.text.trim());
    final customCalRaw = _caloriesController.text.trim();
    final estimatedCalories = customCalRaw.isEmpty
        ? _type.estimateCalories(duration, intensity: _intensity)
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
    final activityTone = SectionColors.activity(theme.brightness);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final autoEstimate = _autoEstimatedCalories;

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
                widget.initial == null ? 'Add activity' : 'Edit activity',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              Text('Activity type', style: theme.textTheme.titleSmall),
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
                      label: Text(type.label),
                      onSelected: (_) => setState(() => _type = type),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Duration (minutes)', style: theme.textTheme.titleSmall),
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
                decoration: const InputDecoration(
                  labelText: 'Duration',
                  suffixText: 'min',
                ),
                validator: DaylogValidators.validateActivityDuration,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 20),
              Text('Effort (optional)', style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  for (final level in ActivityIntensity.values)
                    ChoiceChip(
                      selected: _intensity == level,
                      label: Text(level.label),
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
                          child: Text(
                            'Estimated burn: ~$autoEstimate kcal',
                            style: AppTypography.tabular(
                              theme.textTheme.titleSmall?.copyWith(
                                color: activityTone.onContainer,
                              ),
                            ),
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
                        labelText: 'Custom burn estimate (optional)',
                        hintText: 'Auto: ~$autoEstimate',
                        suffixText: 'kcal',
                        helperText:
                            'Leave blank to use automatic rough estimate',
                      ),
                      validator:
                          DaylogValidators.validateOptionalActivityCalories,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const EstimateDisclaimerBanner(
                compact: true,
                text:
                    'Not medical advice. Activity calorie burn is a rough estimate only and is never exact.',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _noteController,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 140,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  hintText: 'e.g. Park loop, morning stretch session',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: _submit,
                      child: Text(widget.initial == null ? 'Add' : 'Update'),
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
