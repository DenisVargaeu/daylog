import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_shapes.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/models/activity_type.dart';
import '../../../../shared/models/daily_record.dart';

/// Modal bottom sheet for adding or editing a physical activity session.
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
  late TextEditingController _noteController;
  ActivityIntensity? _intensity;

  @override
  void initState() {
    super.initState();
    _type = widget.initial?.type ?? ActivityType.walk;
    _durationController = TextEditingController(
      text: widget.initial?.durationMinutes.toString() ?? '30',
    );
    _noteController = TextEditingController(text: widget.initial?.note ?? '');
    _intensity = widget.initial?.intensity;
  }

  @override
  void dispose() {
    _durationController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final duration = int.parse(_durationController.text.trim());
    final note = _noteController.text.trim();
    Navigator.of(context).pop(
      ActivityItem(
        id: widget.initial?.id,
        type: _type,
        durationMinutes: duration,
        intensity: _intensity,
        note: note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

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
              const SizedBox(height: 18),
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
