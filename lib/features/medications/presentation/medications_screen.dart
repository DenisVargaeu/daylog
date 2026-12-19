import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/section_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../shared/models/medication_item.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/expressive_loading_screen.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../journal/data/journal_repository.dart';
import '../data/medication_reminder_service.dart';
import 'medication_editor_sheet.dart';

typedef _ScheduledDoseSlot = ({
  MedicationItem med,
  String time,
  bool taken,
});

/// Dedicated flat Material 3 Expressive Medications & Supplements screen
/// accessible from `More` (`/more/medications`).
class MedicationsScreen extends ConsumerStatefulWidget {
  const MedicationsScreen({super.key});

  @override
  ConsumerState<MedicationsScreen> createState() => _MedicationsScreenState();
}

class _MedicationsScreenState extends ConsumerState<MedicationsScreen> {
  bool _hasNotifPermission = true;

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    final granted = await ref
        .read(medicationReminderServiceProvider)
        .hasNotificationPermission();
    if (mounted) {
      setState(() => _hasNotifPermission = granted);
    }
  }

  Future<void> _requestPermission() async {
    final granted = await ref
        .read(medicationReminderServiceProvider)
        .requestNotificationPermission();
    if (!mounted) return;
    setState(() => _hasNotifPermission = granted);
    if (granted) {
      final meds = await ref
          .read(journalRepositoryProvider)
          .getAllMedications(includeArchived: false);
      if (!mounted) return;
      await ref
          .read(medicationReminderServiceProvider)
          .syncReminders(meds, l10n: context.l10n);
    }
  }

  Future<void> _toggleDose(MedicationItem med, String time) async {
    HapticFeedback.lightImpact();
    final todayKey = DaylogDateUtils.toDateKey(DaylogDateUtils.today());
    await ref
        .read(journalRepositoryProvider)
        .toggleMedicationDose(todayKey, med, time);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tone = SectionColors.medications(theme.brightness);
    final medsAsync = ref.watch(activeMedicationsProvider);
    final todayAsync = ref.watch(todayRecordProvider);
    final today = DaylogDateUtils.today();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('med_title')),
        actions: [
          FilledButton.tonalIcon(
            onPressed: () async {
              await MedicationEditorSheet.show(context);
              await _checkPermission();
            },
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              backgroundColor: tone.container,
              foregroundColor: tone.onContainer,
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(l10n.t('common_add')),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: medsAsync.when(
        loading: () => ExpressiveLoadingView(label: l10n.t('med_loading')),
        error: (err, _) => EmptyStateView(
          icon: Icons.error_outline_rounded,
          title: l10n.t('med_title'),
          message: err.toString(),
        ),
        data: (meds) {
          if (meds.isEmpty) {
            return EmptyStateView(
              icon: Icons.medication_outlined,
              title: l10n.t('med_empty_title'),
              message: l10n.t('med_empty_body'),
              actionLabel: l10n.t('med_add_title'),
              onAction: () async {
                await MedicationEditorSheet.show(context);
                await _checkPermission();
              },
            );
          }

          final takenSlots = {
            for (final log
                in todayAsync.valueOrNull?.medicationLogs ?? const [])
              log.slotKey,
          };

          // Build chronological today's schedule
          final todaySlots = <_ScheduledDoseSlot>[];
          for (final med in meds) {
            if (!med.isScheduledForDate(today)) continue;
            for (final time in med.scheduleTimes) {
              todaySlots.add((
                med: med,
                time: time,
                taken: takenSlots.contains('${med.id}@$time'),
              ));
            }
          }
          todaySlots.sort((a, b) {
            final t = a.time.compareTo(b.time);
            return t != 0 ? t : a.med.name.compareTo(b.med.name);
          });

          final takenTodayCount = todaySlots.where((s) => s.taken).length;
          final temporaryActive = meds
              .where((m) => m.isTemporary && !m.isCourseCompleted(today))
              .toList();
          final regularActive = meds.where((m) => !m.isTemporary).toList();
          final completedCourses = meds
              .where((m) => m.isTemporary && m.isCourseCompleted(today))
              .toList();
          final anyRemindersEnabled = meds.any(
            (m) => m.reminderEnabled && !m.isCourseCompleted(today),
          );

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 44),
            children: [
              // Permission prompt if user has reminders enabled without OS permission
              if (anyRemindersEnabled && !_hasNotifPermission) ...[
                Material(
                  color: scheme.errorContainer.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(18),
                  child: ListTile(
                    leading: Icon(
                      Icons.notifications_off_outlined,
                      color: scheme.onErrorContainer,
                    ),
                    title: Text(
                      l10n.t('med_notif_perm_title'),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: scheme.onErrorContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      l10n.t('med_notif_perm_body'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onErrorContainer,
                      ),
                    ),
                    trailing: FilledButton(
                      onPressed: _requestPermission,
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      child: Text(l10n.t('med_notif_perm_allow')),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Today's schedule section
              SectionHeader(
                title: l10n.t('med_today_schedule'),
                subtitle: todaySlots.isEmpty
                    ? l10n.t('med_none_today')
                    : l10n.tf('med_today_progress', {
                        'done': takenTodayCount,
                        'total': todaySlots.length,
                      }),
                padding: const EdgeInsets.only(bottom: 8),
              ),
              if (todaySlots.isNotEmpty)
                ExpressiveGroup(
                  children: [
                    for (final slot in todaySlots)
                      _DoseCheckRow(
                        slot: slot,
                        tone: tone,
                        today: today,
                        onToggle: () => _toggleDose(slot.med, slot.time),
                        onEdit: () async {
                          await MedicationEditorSheet.show(
                            context,
                            existing: slot.med,
                          );
                          await _checkPermission();
                        },
                      ),
                  ],
                ),

              // Active temporary courses (e.g. illness / antibiotics)
              if (temporaryActive.isNotEmpty) ...[
                const FlatSectionDivider(height: 28),
                SectionHeader(
                  title: l10n.t('med_section_temporary'),
                  padding: const EdgeInsets.only(bottom: 6),
                ),
                ExpressiveGroup(
                  children: [
                    for (final med in temporaryActive)
                      _MedicationPlanRow(
                        med: med,
                        tone: tone,
                        today: today,
                        onTap: () async {
                          await MedicationEditorSheet.show(
                            context,
                            existing: med,
                          );
                          await _checkPermission();
                        },
                      ),
                  ],
                ),
              ],

              // Regular / ongoing medications & supplements
              if (regularActive.isNotEmpty) ...[
                const FlatSectionDivider(height: 28),
                SectionHeader(
                  title: l10n.t('med_section_regular'),
                  padding: const EdgeInsets.only(bottom: 6),
                ),
                ExpressiveGroup(
                  children: [
                    for (final med in regularActive)
                      _MedicationPlanRow(
                        med: med,
                        tone: tone,
                        today: today,
                        onTap: () async {
                          await MedicationEditorSheet.show(
                            context,
                            existing: med,
                          );
                          await _checkPermission();
                        },
                      ),
                  ],
                ),
              ],

              // Completed temporary courses
              if (completedCourses.isNotEmpty) ...[
                const FlatSectionDivider(height: 28),
                SectionHeader(
                  title: l10n.t('med_section_completed'),
                  padding: const EdgeInsets.only(bottom: 6),
                ),
                ExpressiveGroup(
                  children: [
                    for (final med in completedCourses)
                      _MedicationPlanRow(
                        med: med,
                        tone: tone,
                        today: today,
                        completedCourse: true,
                        onTap: () async {
                          await MedicationEditorSheet.show(
                            context,
                            existing: med,
                          );
                          await _checkPermission();
                        },
                      ),
                  ],
                ),
              ],

              const FlatSectionDivider(height: 28),

              // Neutral non-medical disclaimer
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.t('med_disclaimer'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DoseCheckRow extends StatelessWidget {
  const _DoseCheckRow({
    required this.slot,
    required this.tone,
    required this.today,
    required this.onToggle,
    required this.onEdit,
  });

  final _ScheduledDoseSlot slot;
  final CategoryTone tone;
  final DateTime today;
  final VoidCallback onToggle;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final med = slot.med;
    final progress = med.temporaryCourseProgress(today);

    final subtitleParts = <String>[
      slot.time,
      if (med.dosage != null && med.dosage!.isNotEmpty) med.dosage!,
      if (med.reminderEnabled)
        med.reminderMinutesBefore == 0
            ? l10n.t('med_lead_exact')
            : l10n.tf('med_lead_min_short', {'min': med.reminderMinutesBefore}),
      if (progress != null)
        l10n.tf('med_course_day_of', {
          'day': progress.currentDay,
          'total': progress.totalDays,
        }),
    ];

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      leading: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: slot.taken ? tone.container : scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: slot.taken
                  ? tone.accent
                  : scheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Icon(
            slot.taken ? Icons.check_rounded : Icons.medication_outlined,
            size: 20,
            color: slot.taken ? tone.onContainer : scheme.onSurfaceVariant,
          ),
        ),
      ),
      title: Text(
        med.name,
        style: theme.textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w600,
          decoration: slot.taken ? TextDecoration.lineThrough : null,
          color: slot.taken ? scheme.onSurfaceVariant : scheme.onSurface,
        ),
      ),
      subtitle: Text(
        subtitleParts.join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: IconButton(
        tooltip: l10n.t('common_edit'),
        onPressed: onEdit,
        icon: Icon(
          Icons.edit_outlined,
          size: 19,
          color: scheme.onSurfaceVariant,
        ),
      ),
      onTap: onToggle,
    );
  }
}

class _MedicationPlanRow extends StatelessWidget {
  const _MedicationPlanRow({
    required this.med,
    required this.tone,
    required this.today,
    required this.onTap,
    this.completedCourse = false,
  });

  final MedicationItem med;
  final CategoryTone tone;
  final DateTime today;
  final VoidCallback onTap;
  final bool completedCourse;

  String _formatDays(AppLocalizations l10n) {
    if (med.isEveryDay) return l10n.t('med_every_day');
    final sorted = med.daysOfWeek.toList()..sort();
    return sorted
        .map(
          (d) => DateFormat.E(l10n.languageCode)
              .format(DateTime(2024, 1, d))
              .substring(0, 2),
        )
        .join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final progress = med.temporaryCourseProgress(today);
    final dateFmt = DateFormat.MMMd(l10n.languageCode);

    final parts = <String>[
      med.scheduleTimes.join(', '),
      _formatDays(l10n),
      if (med.reminderEnabled && !completedCourse)
        med.reminderMinutesBefore == 0
            ? '🔔 ${l10n.t('med_lead_exact')}'
            : '🔔 ${l10n.tf('med_lead_min_short', {
                    'min': med.reminderMinutesBefore
                  })}',
    ];

    if (med.isTemporary) {
      if (completedCourse && med.endDateKey != null) {
        final end = DaylogDateUtils.tryParseDateKey(med.endDateKey!);
        if (end != null) {
          parts.add(
            l10n.tf('med_ended_on', {'date': dateFmt.format(end)}),
          );
        }
      } else if (progress != null) {
        parts.add(
          l10n.tf('med_course_day_of', {
            'day': progress.currentDay,
            'total': progress.totalDays,
          }),
        );
      }
    }

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      leading: ExpressiveIconBadge(
        icon: med.isTemporary
            ? Icons.timelapse_rounded
            : Icons.medication_rounded,
        backgroundColor:
            completedCourse ? scheme.surfaceContainerHigh : tone.container,
        foregroundColor:
            completedCourse ? scheme.onSurfaceVariant : tone.onContainer,
      ),
      title: Text(
        med.dosage != null && med.dosage!.isNotEmpty
            ? '${med.name} · ${med.dosage}'
            : med.name,
        style: theme.textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: completedCourse ? scheme.onSurfaceVariant : scheme.onSurface,
        ),
      ),
      subtitle: Text(
        parts.join(' · '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
