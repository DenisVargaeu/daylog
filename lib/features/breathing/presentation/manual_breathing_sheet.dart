import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../shared/models/activity_type.dart';
import '../../../shared/models/daily_record.dart';
import '../domain/breathing_protocol.dart';

/// User-entered manual breathing session ready to save into any daily journal entry.
@immutable
class ManualBreathingEntry {
  const ManualBreathingEntry({
    required this.technique,
    required this.durationMinutes,
    this.pulseBpm,
    this.note,
  });

  final BreathingTechnique technique;
  final int durationMinutes;
  final int? pulseBpm;
  final String? note;

  /// Converts this manual entry into a standard [ActivityItem] for SQLite storage.
  ActivityItem toActivityItem(AppLocalizations l10n) {
    final techTitle = switch (technique) {
      BreathingTechnique.box => l10n.t('breath_tech_box'),
      BreathingTechnique.relax478 => l10n.t('breath_tech_478'),
      BreathingTechnique.coherent => l10n.t('breath_tech_coherent'),
      BreathingTechnique.physiologicalSigh => l10n.t('breath_tech_sigh'),
    };
    final cleanedNote = note?.trim();
    final combinedNote = (cleanedNote != null && cleanedNote.isNotEmpty)
        ? '$techTitle · $cleanedNote'
        : '$techTitle (${technique.cadenceLabel})';
    return ActivityItem(
      type: ActivityType.breathing,
      durationMinutes: durationMinutes,
      intensity: ActivityIntensity.light,
      estimatedCalories: ActivityType.breathing.estimateCalories(
        durationMinutes,
        intensity: ActivityIntensity.light,
      ),
      note: combinedNote,
    );
  }
}

/// Modal sheet for manually logging a breathing exercise (technique, duration
/// in minutes, optional resting BPM, and optional note) directly into the journal.
class ManualBreathingSheet extends StatefulWidget {
  const ManualBreathingSheet({
    super.key,
    this.initialTechnique = BreathingTechnique.box,
    this.initialDurationMinutes = 5,
    this.initialPulseBpm,
  });

  final BreathingTechnique initialTechnique;
  final int initialDurationMinutes;
  final int? initialPulseBpm;

  static Future<ManualBreathingEntry?> show(
    BuildContext context, {
    BreathingTechnique initialTechnique = BreathingTechnique.box,
    int initialDurationMinutes = 5,
    int? initialPulseBpm,
  }) {
    return showModalBottomSheet<ManualBreathingEntry>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => ManualBreathingSheet(
        initialTechnique: initialTechnique,
        initialDurationMinutes: initialDurationMinutes,
        initialPulseBpm: initialPulseBpm,
      ),
    );
  }

  @override
  State<ManualBreathingSheet> createState() => _ManualBreathingSheetState();
}

class _ManualBreathingSheetState extends State<ManualBreathingSheet> {
  static const List<int> _quickMinutes = [1, 2, 3, 5, 10, 15];

  late BreathingTechnique _technique = widget.initialTechnique;
  late final TextEditingController _minutesController = TextEditingController(
    text: '${widget.initialDurationMinutes}',
  );
  late final TextEditingController _bpmController = TextEditingController(
    text: widget.initialPulseBpm != null ? '${widget.initialPulseBpm}' : '',
  );
  final TextEditingController _noteController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _minutesController.dispose();
    _bpmController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String _techLabel(AppLocalizations l10n, BreathingTechnique t) {
    return switch (t) {
      BreathingTechnique.box => l10n.t('breath_tech_box'),
      BreathingTechnique.relax478 => l10n.t('breath_tech_478'),
      BreathingTechnique.coherent => l10n.t('breath_tech_coherent'),
      BreathingTechnique.physiologicalSigh => l10n.t('breath_tech_sigh'),
    };
  }

  void _submit() {
    final l10n = context.l10n;
    final mins = int.tryParse(_minutesController.text.trim());
    if (mins == null || mins < 1 || mins > 180) {
      setState(() => _errorText = l10n.t('breath_manual_invalid_min'));
      return;
    }

    int? bpm;
    final rawBpm = _bpmController.text.trim();
    if (rawBpm.isNotEmpty) {
      bpm = int.tryParse(rawBpm);
      if (bpm == null || bpm < 35 || bpm > 220) {
        setState(() => _errorText = l10n.t('breath_manual_invalid_bpm'));
        return;
      }
    }

    final note = _noteController.text.trim();
    Navigator.of(context).pop(
      ManualBreathingEntry(
        technique: _technique,
        durationMinutes: mins,
        pulseBpm: bpm,
        note: note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final selectedMinutes = int.tryParse(_minutesController.text.trim());

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0284C7).withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.air_rounded,
                    color: Color(0xFF0284C7),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.t('breath_manual_title'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        l10n.t('breath_manual_sub'),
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

            // Technique selector chips
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in BreathingTechnique.values)
                  ChoiceChip(
                    label: Text(_techLabel(l10n, t)),
                    selected: _technique == t,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _technique = t);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // Quick duration chips + manual numeric duration field
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in _quickMinutes)
                  ChoiceChip(
                    label: Text('$m ${l10n.t('breath_min_unit')}'),
                    selected: selectedMinutes == m,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _errorText = null;
                        _minutesController.text = '$m';
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minutesController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: l10n.t('breath_manual_minutes_label'),
                      suffixText: l10n.t('breath_min_unit'),
                    ),
                    onChanged: (_) => setState(() => _errorText = null),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _bpmController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: l10n.t('breath_manual_bpm_label'),
                      hintText: '64',
                      suffixText: 'BPM',
                    ),
                    onChanged: (_) => setState(() => _errorText = null),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              maxLength: 100,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.t('breath_manual_note_label'),
                hintText: l10n.t('breath_manual_note_hint'),
                counterText: '',
              ),
            ),

            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
              ),
            ],

            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.check_rounded),
              label: Text(l10n.t('breath_manual_save')),
            ),
          ],
        ),
      ),
    );
  }
}
