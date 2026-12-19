import 'package:flutter/foundation.dart';

import '../../core/utils/date_utils.dart';

/// A user-defined medication or supplement with schedule, optional pre-dose
/// reminder offset (e.g. 20 minutes before), and optional temporary course mode
/// (e.g. antibiotics for 7 days during illness).
@immutable
class MedicationItem {
  const MedicationItem({
    required this.id,
    required this.name,
    this.dosage,
    this.scheduleTimes = const ['08:00'],
    this.daysOfWeek = allWeekdays,
    this.reminderEnabled = true,
    this.reminderMinutesBefore = 20,
    this.isTemporary = false,
    this.startDateKey,
    this.endDateKey,
    this.notes,
    this.isArchived = false,
    required this.createdAt,
  });

  static const Set<int> allWeekdays = {1, 2, 3, 4, 5, 6, 7};

  /// Quick preset time slots (`HH:mm`) offered in the editor.
  static const List<({String time, String labelKey})> timePresets = [
    (time: '08:00', labelKey: 'med_time_morning'),
    (time: '13:00', labelKey: 'med_time_noon'),
    (time: '20:00', labelKey: 'med_time_evening'),
    (time: '22:00', labelKey: 'med_time_bedtime'),
  ];

  /// Quick reminder lead-time options (minutes before scheduled dose).
  static const List<int> reminderLeadOptions = [0, 5, 10, 15, 20, 30, 60];

  /// Quick temporary-course duration presets (days).
  static const List<int> temporaryDurationPresets = [3, 5, 7, 10, 14];

  final int id;
  final String name;
  final String? dosage;

  /// Canonical `HH:mm` 24-hour dose times, sorted chronologically.
  final List<String> scheduleTimes;

  /// ISO weekdays (`1` = Monday .. `7` = Sunday) when this medication applies.
  final Set<int> daysOfWeek;
  final bool reminderEnabled;
  final int reminderMinutesBefore;

  /// When true, this medication is a short-term course active only between
  /// [startDateKey] and [endDateKey] inclusive (e.g. antibiotics for 7 days).
  final bool isTemporary;
  final String? startDateKey;
  final String? endDateKey;
  final String? notes;
  final bool isArchived;
  final DateTime createdAt;

  bool get isEveryDay => daysOfWeek.length == 7;

  /// Returns true if this medication is scheduled on [date] (considering
  /// archive state, temporary course date range, and weekday selection).
  bool isScheduledForDate(DateTime date) {
    if (isArchived) return false;
    final day = DaylogDateUtils.dateOnly(date);
    if (!daysOfWeek.contains(day.weekday)) return false;

    if (isTemporary) {
      final key = DaylogDateUtils.toDateKey(day);
      if (startDateKey != null && key.compareTo(startDateKey!) < 0) {
        return false;
      }
      if (endDateKey != null && key.compareTo(endDateKey!) > 0) {
        return false;
      }
    }
    return scheduleTimes.isNotEmpty;
  }

  /// True when a temporary course has already passed its [endDateKey].
  bool isCourseCompleted([DateTime? referenceDate]) {
    if (!isTemporary || endDateKey == null) return false;
    final refKey = DaylogDateUtils.toDateKey(
      DaylogDateUtils.dateOnly(referenceDate ?? DaylogDateUtils.today()),
    );
    return refKey.compareTo(endDateKey!) > 0;
  }

  /// True when a temporary course has not yet started on [referenceDate].
  bool isCourseUpcoming([DateTime? referenceDate]) {
    if (!isTemporary || startDateKey == null) return false;
    final refKey = DaylogDateUtils.toDateKey(
      DaylogDateUtils.dateOnly(referenceDate ?? DaylogDateUtils.today()),
    );
    return refKey.compareTo(startDateKey!) < 0;
  }

  /// Returns 1-based `(currentDay, totalDays)` progress for a temporary course.
  ({int currentDay, int totalDays})? temporaryCourseProgress([
    DateTime? referenceDate,
  ]) {
    if (!isTemporary || startDateKey == null || endDateKey == null) {
      return null;
    }
    final start = DaylogDateUtils.tryParseDateKey(startDateKey!);
    final end = DaylogDateUtils.tryParseDateKey(endDateKey!);
    if (start == null || end == null || end.isBefore(start)) return null;
    final totalDays = end.difference(start).inDays + 1;
    final ref = DaylogDateUtils.dateOnly(
      referenceDate ?? DaylogDateUtils.today(),
    );
    final rawDay = ref.difference(start).inDays + 1;
    final clampedDay = rawDay.clamp(1, totalDays);
    return (currentDay: clampedDay, totalDays: totalDays);
  }

  /// Computes the next reminder trigger timestamp strictly after [now] for
  /// a single [scheduledTime] (`HH:mm`), or `null` if reminders are disabled,
  /// archived, or the temporary course has ended.
  DateTime? nextTriggerForSlot(String scheduledTime, DateTime now) {
    if (isArchived || !reminderEnabled) return null;
    final parsed = parseTime(scheduledTime);
    if (parsed == null) return null;

    final startDay = DaylogDateUtils.dateOnly(now);
    // Search up to 370 days ahead (handles upcoming courses or weekly slots).
    for (var offset = 0; offset <= 370; offset++) {
      final candidateDay = DateTime(
        startDay.year,
        startDay.month,
        startDay.day + offset,
      );
      if (isTemporary && endDateKey != null) {
        final candKey = DaylogDateUtils.toDateKey(candidateDay);
        if (candKey.compareTo(endDateKey!) > 0) return null;
      }
      if (!isScheduledForDate(candidateDay)) continue;

      final doseTime = DateTime(
        candidateDay.year,
        candidateDay.month,
        candidateDay.day,
        parsed.hour,
        parsed.minute,
      );
      final triggerTime = doseTime.subtract(
        Duration(minutes: reminderMinutesBefore.clamp(0, 180)),
      );
      if (triggerTime.isAfter(now)) {
        return triggerTime;
      }
    }
    return null;
  }

  static ({int hour, int minute})? parseTime(String raw) {
    final parts = raw.trim().split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return (hour: h, minute: m);
  }

  static String formatTime(int hour, int minute) {
    final h = hour.clamp(0, 23).toString().padLeft(2, '0');
    final m = minute.clamp(0, 59).toString().padLeft(2, '0');
    return '$h:$m';
  }

  static List<String> parseTimesCsv(String raw) {
    if (raw.trim().isEmpty) return const ['08:00'];
    final unique = <String>{};
    for (final part in raw.split(',')) {
      final parsed = parseTime(part);
      if (parsed != null) {
        unique.add(formatTime(parsed.hour, parsed.minute));
      }
    }
    if (unique.isEmpty) return const ['08:00'];
    final sorted = unique.toList()..sort();
    return List.unmodifiable(sorted);
  }

  static String timesToCsv(Iterable<String> times) {
    final unique = <String>{};
    for (final raw in times) {
      final parsed = parseTime(raw);
      if (parsed != null) {
        unique.add(formatTime(parsed.hour, parsed.minute));
      }
    }
    final sorted = unique.toList()..sort();
    return sorted.join(',');
  }

  static Set<int> parseDaysCsv(String raw) {
    if (raw.trim().isEmpty) return allWeekdays;
    final out = <int>{};
    for (final part in raw.split(',')) {
      final day = int.tryParse(part.trim());
      if (day != null && day >= 1 && day <= 7) {
        out.add(day);
      }
    }
    return out.isEmpty ? allWeekdays : Set.unmodifiable(out);
  }

  static String daysToCsv(Iterable<int> days) {
    final sorted = days.where((d) => d >= 1 && d <= 7).toSet().toList()..sort();
    if (sorted.isEmpty) return '1,2,3,4,5,6,7';
    return sorted.join(',');
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is MedicationItem &&
            id == other.id &&
            name == other.name &&
            dosage == other.dosage &&
            listEquals(scheduleTimes, other.scheduleTimes) &&
            setEquals(daysOfWeek, other.daysOfWeek) &&
            reminderEnabled == other.reminderEnabled &&
            reminderMinutesBefore == other.reminderMinutesBefore &&
            isTemporary == other.isTemporary &&
            startDateKey == other.startDateKey &&
            endDateKey == other.endDateKey &&
            notes == other.notes &&
            isArchived == other.isArchived;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        dosage,
        Object.hashAll(scheduleTimes),
        Object.hashAllUnordered(daysOfWeek),
        reminderEnabled,
        reminderMinutesBefore,
        isTemporary,
        startDateKey,
        endDateKey,
        notes,
        isArchived,
      );
}

/// A single taken medication/supplement dose recorded on a daily journal entry.
@immutable
class MedicationLogItem {
  const MedicationLogItem({
    this.id,
    required this.medicationId,
    required this.medicationName,
    this.dosage,
    required this.scheduledTime,
    required this.takenAt,
  });

  final int? id;
  final int medicationId;
  final String medicationName;
  final String? dosage;

  /// Scheduled dose slot (`HH:mm`), allowing independent morning/evening check-offs.
  final String scheduledTime;
  final DateTime takenAt;

  /// Canonical key identifying a `(medicationId, scheduledTime)` slot on a day.
  String get slotKey => '$medicationId@$scheduledTime';

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is MedicationLogItem &&
            id == other.id &&
            medicationId == other.medicationId &&
            medicationName == other.medicationName &&
            dosage == other.dosage &&
            scheduledTime == other.scheduledTime;
  }

  @override
  int get hashCode =>
      Object.hash(id, medicationId, medicationName, dosage, scheduledTime);
}
