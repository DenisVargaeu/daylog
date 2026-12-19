import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/section_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../shared/models/medication_item.dart';
import '../../journal/data/journal_repository.dart';
import '../data/medication_reminder_service.dart';

/// Bottom sheet for creating or editing a medication/supplement schedule,
/// including multi-time slots, weekday selection, pre-dose reminder lead time
/// (default 20 min before), and optional temporary course mode (e.g. illness).
class MedicationEditorSheet extends ConsumerStatefulWidget {
  const MedicationEditorSheet({
    super.key,
    this.existing,
  });

  final MedicationItem? existing;

  static Future<bool?> show(
    BuildContext context, {
    MedicationItem? existing,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => MedicationEditorSheet(existing: existing),
    );
  }

  @override
  ConsumerState<MedicationEditorSheet> createState() =>
      _MedicationEditorSheetState();
}

class _MedicationEditorSheetState extends ConsumerState<MedicationEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _dosageController;
  late final TextEditingController _notesController;

  late List<String> _times;
  late Set<int> _daysOfWeek;
  late bool _reminderEnabled;
  late int _reminderMinutesBefore;
  late bool _isTemporary;
  late DateTime _startDate;
  late DateTime _endDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final today = DaylogDateUtils.today();
    _nameController = TextEditingController(text: existing?.name ?? '');
    _dosageController = TextEditingController(text: existing?.dosage ?? '');
    _notesController = TextEditingController(text: existing?.notes ?? '');

    _times = List<String>.from(existing?.scheduleTimes ?? const ['08:00']);
    _daysOfWeek = Set<int>.from(
      existing?.daysOfWeek ?? MedicationItem.allWeekdays,
    );
    _reminderEnabled = existing?.reminderEnabled ?? true;
    _reminderMinutesBefore = existing?.reminderMinutesBefore ?? 20;
    _isTemporary = existing?.isTemporary ?? false;
    _startDate = (existing?.startDateKey != null
            ? DaylogDateUtils.tryParseDateKey(existing!.startDateKey!)
            : null) ??
        today;
    _endDate = (existing?.endDateKey != null
            ? DaylogDateUtils.tryParseDateKey(existing!.endDateKey!)
            : null) ??
        DateTime(
            today.year, today.month, today.day + 6); // 7-day default course
    if (_endDate.isBefore(_startDate)) {
      _endDate = _startDate;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _togglePresetTime(String time) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_times.contains(time)) {
        if (_times.length > 1) {
          _times.remove(time);
        }
      } else {
        _times.add(time);
        _times.sort();
      }
    });
  }

  Future<void> _addCustomTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked == null || !mounted) return;
    final formatted = MedicationItem.formatTime(picked.hour, picked.minute);
    HapticFeedback.selectionClick();
    setState(() {
      if (!_times.contains(formatted)) {
        _times.add(formatted);
        _times.sort();
      }
    });
  }

  void _toggleWeekday(int weekday) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_daysOfWeek.contains(weekday)) {
        if (_daysOfWeek.length > 1) {
          _daysOfWeek.remove(weekday);
        }
      } else {
        _daysOfWeek.add(weekday);
      }
    });
  }

  void _applyTemporaryDays(int days) {
    HapticFeedback.selectionClick();
    setState(() {
      _endDate = DateTime(
        _startDate.year,
        _startDate.month,
        _startDate.day + days - 1,
      );
    });
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2100, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      final duration = _endDate.difference(_startDate).inDays.clamp(0, 365);
      _startDate = DaylogDateUtils.dateOnly(picked);
      _endDate = DateTime(
        _startDate.year,
        _startDate.month,
        _startDate.day + duration,
      );
    });
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate.isBefore(_startDate) ? _startDate : _endDate,
      firstDate: _startDate,
      lastDate: DateTime(2100, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _endDate = DaylogDateUtils.dateOnly(picked);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);

    try {
      final repo = ref.read(journalRepositoryProvider);
      final reminderService = ref.read(medicationReminderServiceProvider);
      final l10n = context.l10n;

      final startKey =
          _isTemporary ? DaylogDateUtils.toDateKey(_startDate) : null;
      final endKey = _isTemporary ? DaylogDateUtils.toDateKey(_endDate) : null;

      if (widget.existing == null) {
        await repo.createMedication(
          name: _nameController.text.trim(),
          dosage: _dosageController.text.trim(),
          scheduleTimes: _times,
          daysOfWeek: _daysOfWeek,
          reminderEnabled: _reminderEnabled,
          reminderMinutesBefore: _reminderMinutesBefore,
          isTemporary: _isTemporary,
          startDateKey: startKey,
          endDateKey: endKey,
          notes: _notesController.text.trim(),
        );
      } else {
        await repo.updateMedication(
          id: widget.existing!.id,
          name: _nameController.text.trim(),
          dosage: _dosageController.text.trim(),
          scheduleTimes: _times,
          daysOfWeek: _daysOfWeek,
          reminderEnabled: _reminderEnabled,
          reminderMinutesBefore: _reminderMinutesBefore,
          isTemporary: _isTemporary,
          startDateKey: startKey,
          endDateKey: endKey,
          notes: _notesController.text.trim(),
        );
      }

      if (_reminderEnabled) {
        await reminderService.requestNotificationPermission();
      }
      final allActive = await repo.getAllMedications(includeArchived: false);
      await reminderService.syncReminders(allActive, l10n: l10n);

      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error')),
      );
    }
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null || _saving) return;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.t('med_delete_title')),
        content: Text(l10n.tf('med_delete_body', {'name': existing.name})),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.t('common_cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.t('common_delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    final repo = ref.read(journalRepositoryProvider);
    final reminderService = ref.read(medicationReminderServiceProvider);
    await repo.deleteMedication(existing.id);
    final remaining = await repo.getAllMedications(includeArchived: false);
    if (!mounted) return;
    await reminderService.syncReminders(remaining, l10n: l10n);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tone = SectionColors.medications(theme.brightness);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isEditing = widget.existing != null;
    final durationDays = _endDate.difference(_startDate).inDays + 1;
    final dateFmt = DateFormat.MMMd(l10n.languageCode);

    final customTimes = [
      for (final t in _times)
        if (!MedicationItem.timePresets.any((p) => p.time == t)) t,
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + bottomInset),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(
              children: [
                Expanded(
                  child: Text(
                    isEditing
                        ? l10n.t('med_edit_title')
                        : l10n.t('med_add_title'),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (isEditing)
                  IconButton(
                    tooltip: l10n.t('common_delete'),
                    onPressed: _saving ? null : _delete,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: scheme.error,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // Name
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 80,
              decoration: InputDecoration(
                labelText: l10n.t('med_name_label'),
                hintText: l10n.t('med_name_hint'),
                counterText: '',
                prefixIcon: const Icon(Icons.medication_outlined),
                filled: true,
                fillColor: scheme.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return l10n.t('med_name_required');
                }
                return null;
              },
            ),
            const SizedBox(height: 10),

            // Dosage + notes row
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _dosageController,
                    maxLength: 48,
                    decoration: InputDecoration(
                      labelText: l10n.t('med_dosage_label'),
                      hintText: l10n.t('med_dosage_hint'),
                      counterText: '',
                      filled: true,
                      fillColor: scheme.surfaceContainerLow,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _notesController,
                    maxLength: 80,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: l10n.t('med_note_label'),
                      hintText: l10n.t('med_note_hint'),
                      counterText: '',
                      filled: true,
                      fillColor: scheme.surfaceContainerLow,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // Time slots (Morning / Noon / Evening / Bedtime + Custom)
            Row(
              children: [
                Text(
                  l10n.t('med_times_label'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _addCustomTime,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.add_alarm_rounded, size: 17),
                  label: Text(l10n.t('med_add_custom_time')),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final preset in MedicationItem.timePresets)
                  FilterChip(
                    label: Text(
                      '${l10n.t(preset.labelKey)} · ${preset.time}',
                    ),
                    selected: _times.contains(preset.time),
                    showCheckmark: false,
                    selectedColor: tone.container,
                    backgroundColor: scheme.surfaceContainerLow,
                    labelStyle: theme.textTheme.labelMedium?.copyWith(
                      color: _times.contains(preset.time)
                          ? tone.onContainer
                          : scheme.onSurface,
                      fontWeight: _times.contains(preset.time)
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                    onSelected: (_) => _togglePresetTime(preset.time),
                  ),
                for (final custom in customTimes)
                  InputChip(
                    label: Text(custom),
                    selected: true,
                    showCheckmark: false,
                    selectedColor: tone.container,
                    labelStyle: theme.textTheme.labelMedium?.copyWith(
                      color: tone.onContainer,
                      fontWeight: FontWeight.w700,
                    ),
                    onDeleted: _times.length > 1
                        ? () => setState(() => _times.remove(custom))
                        : null,
                  ),
              ],
            ),

            const SizedBox(height: 18),

            // Days of week selector
            Row(
              children: [
                Text(
                  l10n.t('med_days_label'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                if (_daysOfWeek.length < 7)
                  TextButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(
                        () => _daysOfWeek = Set<int>.from(
                          MedicationItem.allWeekdays,
                        ),
                      );
                    },
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(l10n.t('med_every_day')),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var day = 1; day <= 7; day++) ...[
                  Expanded(
                    child: _WeekdayPill(
                      label: DateFormat.E(l10n.languageCode)
                          .format(DateTime(2024, 1, day))
                          .substring(0, 2),
                      selected: _daysOfWeek.contains(day),
                      tone: tone,
                      onTap: () => _toggleWeekday(day),
                    ),
                  ),
                  if (day < 7) const SizedBox(width: 6),
                ],
              ],
            ),

            const SizedBox(height: 18),

            // Temporary course toggle (e.g. antibiotics / short illness)
            Material(
              color: _isTemporary
                  ? tone.container.withValues(alpha: 0.42)
                  : scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    secondary: Icon(
                      Icons.timelapse_rounded,
                      color: _isTemporary
                          ? tone.onContainer
                          : scheme.onSurfaceVariant,
                    ),
                    title: Text(l10n.t('med_temporary_title')),
                    subtitle: Text(l10n.t('med_temporary_sub')),
                    value: _isTemporary,
                    onChanged: (val) {
                      HapticFeedback.selectionClick();
                      setState(() => _isTemporary = val);
                    },
                  ),
                  if (_isTemporary)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final d
                                  in MedicationItem.temporaryDurationPresets)
                                ChoiceChip(
                                  label: Text(
                                    l10n.tf('med_duration_days', {'days': d}),
                                  ),
                                  selected: durationDays == d,
                                  showCheckmark: false,
                                  selectedColor: tone.container,
                                  onSelected: (_) => _applyTemporaryDays(d),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _pickStartDate,
                                  icon: const Icon(
                                    Icons.calendar_today_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    '${l10n.t('med_start_date')}: ${dateFmt.format(_startDate)}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _pickEndDate,
                                  icon: const Icon(
                                    Icons.event_available_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    '${l10n.t('med_end_date')}: ${dateFmt.format(_endDate)}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Pre-dose offline reminder toggle & lead-time chips
            Material(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    secondary: Icon(
                      Icons.notifications_active_outlined,
                      color: _reminderEnabled
                          ? tone.accent
                          : scheme.onSurfaceVariant,
                    ),
                    title: Text(l10n.t('med_reminder_title')),
                    subtitle: Text(
                      _reminderEnabled
                          ? (_reminderMinutesBefore == 0
                              ? l10n.t('med_reminder_at_time')
                              : l10n.tf('med_reminder_before', {
                                  'min': _reminderMinutesBefore,
                                }))
                          : l10n.t('med_reminder_off_sub'),
                    ),
                    value: _reminderEnabled,
                    onChanged: (val) {
                      HapticFeedback.selectionClick();
                      setState(() => _reminderEnabled = val);
                    },
                  ),
                  if (_reminderEnabled)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final mins in MedicationItem.reminderLeadOptions)
                            ChoiceChip(
                              label: Text(
                                mins == 0
                                    ? l10n.t('med_lead_exact')
                                    : l10n.tf('med_lead_min_short', {
                                        'min': mins,
                                      }),
                              ),
                              selected: _reminderMinutesBefore == mins,
                              showCheckmark: false,
                              selectedColor: tone.container,
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setState(() => _reminderMinutesBefore = mins);
                              },
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(l10n.t('common_save')),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekdayPill extends StatelessWidget {
  const _WeekdayPill({
    required this.label,
    required this.selected,
    required this.tone,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final CategoryTone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? tone.container : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelMedium?.copyWith(
            color: selected ? tone.onContainer : scheme.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
