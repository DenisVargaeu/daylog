import 'package:flutter/material.dart';

import '../../core/utils/date_utils.dart';
import 'activity_type.dart';
import 'mood_level.dart';
import 'sleep_quality.dart';

/// A single physical activity session recorded within a daily journal entry.
@immutable
class ActivityItem {
  const ActivityItem({
    this.id,
    required this.type,
    required this.durationMinutes,
    this.intensity,
    this.note,
  });

  final int? id;
  final ActivityType type;
  final int durationMinutes;
  final ActivityIntensity? intensity;
  final String? note;

  ActivityItem copyWith({
    int? id,
    ActivityType? type,
    int? durationMinutes,
    ActivityIntensity? intensity,
    bool clearIntensity = false,
    String? note,
    bool clearNote = false,
  }) {
    return ActivityItem(
      id: id ?? this.id,
      type: type ?? this.type,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      intensity: clearIntensity ? null : (intensity ?? this.intensity),
      note: clearNote ? null : (note ?? this.note),
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ActivityItem &&
            id == other.id &&
            type == other.type &&
            durationMinutes == other.durationMinutes &&
            intensity == other.intensity &&
            note == other.note;
  }

  @override
  int get hashCode => Object.hash(id, type, durationMinutes, intensity, note);
}

/// User-defined or starter daily habit definition.
@immutable
class HabitDefinition {
  const HabitDefinition({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.sortOrder,
    required this.isArchived,
    required this.createdAt,
  });

  final int id;
  final String name;
  final String iconKey;
  final int sortOrder;
  final bool isArchived;
  final DateTime createdAt;

  IconData get icon => habitIconForKey(iconKey);

  static const Map<String, IconData> availableIcons = {
    'stretch': Icons.accessibility_new_rounded,
    'walk': Icons.park_rounded,
    'book': Icons.menu_book_rounded,
    'mindful': Icons.spa_rounded,
    'moon': Icons.bedtime_rounded,
    'water': Icons.water_drop_rounded,
    'sun': Icons.wb_sunny_rounded,
    'journal': Icons.edit_note_rounded,
    'leaf': Icons.eco_rounded,
    'music': Icons.headphones_rounded,
    'check': Icons.check_circle_outline_rounded,
  };

  static IconData habitIconForKey(String key) =>
      availableIcons[key] ?? Icons.check_circle_outline_rounded;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is HabitDefinition &&
            id == other.id &&
            name == other.name &&
            iconKey == other.iconKey &&
            sortOrder == other.sortOrder &&
            isArchived == other.isArchived;
  }

  @override
  int get hashCode => Object.hash(id, name, iconKey, sortOrder, isArchived);
}

/// Complete domain representation of a single day's journal entry,
/// including attached physical activities and completed habit IDs.
@immutable
class DailyRecord {
  const DailyRecord({
    this.id,
    required this.dateKey,
    this.weightKg,
    this.heightCm,
    this.sleepMinutes,
    this.sleepQuality,
    this.hydrationMl,
    this.mood,
    this.notes,
    this.activities = const [],
    this.completedHabitIds = const {},
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String dateKey;
  final double? weightKg;
  final double? heightCm;
  final int? sleepMinutes;
  final SleepQuality? sleepQuality;
  final int? hydrationMl;
  final MoodLevel? mood;
  final String? notes;
  final List<ActivityItem> activities;
  final Set<int> completedHabitIds;
  final DateTime createdAt;
  final DateTime updatedAt;

  DateTime get date => DaylogDateUtils.parseDateKey(dateKey);

  int get totalActivityMinutes =>
      activities.fold(0, (sum, item) => sum + item.durationMinutes);

  bool get hasAnyContent =>
      weightKg != null ||
      heightCm != null ||
      sleepMinutes != null ||
      sleepQuality != null ||
      hydrationMl != null ||
      mood != null ||
      (notes != null && notes!.trim().isNotEmpty) ||
      activities.isNotEmpty ||
      completedHabitIds.isNotEmpty;

  /// Count of populated core dimensions for quick overview badges.
  int get recordedFieldCount {
    var count = 0;
    if (mood != null) count++;
    if (sleepMinutes != null || sleepQuality != null) count++;
    if (hydrationMl != null && hydrationMl! > 0) count++;
    if (activities.isNotEmpty) count++;
    if (completedHabitIds.isNotEmpty) count++;
    if (weightKg != null || heightCm != null) count++;
    if (notes != null && notes!.trim().isNotEmpty) count++;
    return count;
  }

  DailyRecord copyWith({
    int? id,
    String? dateKey,
    double? weightKg,
    bool clearWeight = false,
    double? heightCm,
    bool clearHeight = false,
    int? sleepMinutes,
    bool clearSleepMinutes = false,
    SleepQuality? sleepQuality,
    bool clearSleepQuality = false,
    int? hydrationMl,
    bool clearHydration = false,
    MoodLevel? mood,
    bool clearMood = false,
    String? notes,
    bool clearNotes = false,
    List<ActivityItem>? activities,
    Set<int>? completedHabitIds,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DailyRecord(
      id: id ?? this.id,
      dateKey: dateKey ?? this.dateKey,
      weightKg: clearWeight ? null : (weightKg ?? this.weightKg),
      heightCm: clearHeight ? null : (heightCm ?? this.heightCm),
      sleepMinutes:
          clearSleepMinutes ? null : (sleepMinutes ?? this.sleepMinutes),
      sleepQuality:
          clearSleepQuality ? null : (sleepQuality ?? this.sleepQuality),
      hydrationMl: clearHydration ? null : (hydrationMl ?? this.hydrationMl),
      mood: clearMood ? null : (mood ?? this.mood),
      notes: clearNotes ? null : (notes ?? this.notes),
      activities: activities ?? this.activities,
      completedHabitIds: completedHabitIds ?? this.completedHabitIds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
