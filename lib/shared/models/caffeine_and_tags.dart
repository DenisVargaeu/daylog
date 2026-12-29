import 'package:flutter/material.dart';

/// Common caffeinated drinks with rough everyday reference caffeine values (mg).
///
/// All values are approximate reference estimates and never medical advice.
enum CaffeineDrinkType {
  espresso('espresso', 'Espresso', 65, Icons.coffee_rounded),
  coffee('coffee', 'Filter coffee', 95, Icons.local_cafe_rounded),
  latte('latte', 'Latte / Cappuccino', 80, Icons.coffee_maker_rounded),
  tea('tea', 'Black / Green tea', 40, Icons.emoji_food_beverage_rounded),
  matcha('matcha', 'Matcha', 70, Icons.eco_rounded),
  energyDrink('energy_drink', 'Energy drink', 115, Icons.bolt_rounded),
  cola('cola', 'Cola / Soda', 35, Icons.local_drink_rounded),
  custom('custom', 'Custom drink', 80, Icons.tune_rounded);

  const CaffeineDrinkType(
    this.key,
    this.defaultLabel,
    this.defaultMg,
    this.icon,
  );

  final String key;
  final String defaultLabel;
  final int defaultMg;
  final IconData icon;

  static CaffeineDrinkType fromKey(String? key) {
    for (final value in values) {
      if (value.key == key) return value;
    }
    return CaffeineDrinkType.coffee;
  }
}

/// A single caffeinated beverage logged within a daily journal entry.
@immutable
class CaffeineLogItem {
  const CaffeineLogItem({
    this.id,
    required this.drinkType,
    required this.caffeineMg,
    required this.timeOfDay,
    this.note,
  });

  final int? id;
  final CaffeineDrinkType drinkType;

  /// Approximate caffeine amount in milligrams (1..1500 mg).
  final int caffeineMg;

  /// Local time formatted as `HH:mm` (24-hour clock).
  final String timeOfDay;

  final String? note;

  /// Minutes since midnight for chronological sorting and afternoon/evening checks.
  int get timeMinutes {
    final parts = timeOfDay.split(':');
    if (parts.length != 2) return 0;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return (h.clamp(0, 23) * 60) + m.clamp(0, 59);
  }

  /// Whether this drink was logged at or after 14:00 (2:00 PM), commonly used
  /// as a neutral reference point when exploring afternoon caffeine vs. sleep.
  bool get isAfternoonOrEvening => timeMinutes >= 14 * 60;

  static String formatTimeOfDay(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static String formatFlutterTime(TimeOfDay tod) {
    final h = tod.hour.toString().padLeft(2, '0');
    final m = tod.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static TimeOfDay parseFlutterTime(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return const TimeOfDay(hour: 9, minute: 0);
    final h = (int.tryParse(parts[0]) ?? 9).clamp(0, 23);
    final m = (int.tryParse(parts[1]) ?? 0).clamp(0, 59);
    return TimeOfDay(hour: h, minute: m);
  }

  CaffeineLogItem copyWith({
    int? id,
    CaffeineDrinkType? drinkType,
    int? caffeineMg,
    String? timeOfDay,
    String? note,
    bool clearNote = false,
  }) {
    return CaffeineLogItem(
      id: id ?? this.id,
      drinkType: drinkType ?? this.drinkType,
      caffeineMg: caffeineMg ?? this.caffeineMg,
      timeOfDay: timeOfDay ?? this.timeOfDay,
      note: clearNote ? null : (note ?? this.note),
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is CaffeineLogItem &&
            id == other.id &&
            drinkType == other.drinkType &&
            caffeineMg == other.caffeineMg &&
            timeOfDay == other.timeOfDay &&
            note == other.note;
  }

  @override
  int get hashCode => Object.hash(id, drinkType, caffeineMg, timeOfDay, note);
}

enum DayTagCategory {
  body,
  mind,
  context,
}

/// Built-in neutral tags for physical feelings, energy states, and day context.
/// Users can also attach short custom text tags alongside these presets.
enum BuiltInDayTag {
  headache('headache', DayTagCategory.body, Icons.psychology_alt_rounded),
  fatigue('fatigue', DayTagCategory.body, Icons.battery_2_bar_rounded),
  soreness('soreness', DayTagCategory.body, Icons.accessibility_new_rounded),
  illness('illness', DayTagCategory.body, Icons.thermostat_rounded),
  digestion('digestion', DayTagCategory.body, Icons.spa_outlined),
  stressed('stressed', DayTagCategory.mind, Icons.waves_rounded),
  focused('focused', DayTagCategory.mind, Icons.center_focus_strong_rounded),
  energized('energized', DayTagCategory.mind, Icons.wb_sunny_rounded),
  calm('calm', DayTagCategory.mind, Icons.self_improvement_rounded),
  social('social', DayTagCategory.context, Icons.groups_rounded),
  travel('travel', DayTagCategory.context, Icons.luggage_rounded),
  outdoors('outdoors', DayTagCategory.context, Icons.park_rounded);

  const BuiltInDayTag(this.key, this.category, this.icon);

  final String key;
  final DayTagCategory category;
  final IconData icon;

  static BuiltInDayTag? tryFromKey(String raw) {
    final normalized = raw.trim().toLowerCase();
    for (final tag in values) {
      if (tag.key == normalized) return tag;
    }
    return null;
  }

  static IconData iconForKey(String raw) {
    return tryFromKey(raw)?.icon ?? Icons.label_outline_rounded;
  }
}

/// Serializes and parses normalized day tags cleanly for CSV storage.
abstract final class DayTagCodec {
  static const int maxTagsPerDay = 20;
  static const int maxTagLength = 32;

  static List<String> parseCsv(String? csv) {
    if (csv == null || csv.trim().isEmpty) return const [];
    final result = <String>[];
    final seen = <String>{};
    for (final raw in csv.split(',')) {
      final clean = sanitizeTag(raw);
      if (clean != null && seen.add(clean.toLowerCase())) {
        result.add(clean);
        if (result.length >= maxTagsPerDay) break;
      }
    }
    return List.unmodifiable(result);
  }

  static String? toCsv(Iterable<String> tags) {
    final normalized = normalizeList(tags);
    if (normalized.isEmpty) return null;
    return normalized.join(',');
  }

  static List<String> normalizeList(Iterable<String> tags) {
    final result = <String>[];
    final seen = <String>{};
    for (final raw in tags) {
      final clean = sanitizeTag(raw);
      if (clean != null && seen.add(clean.toLowerCase())) {
        result.add(clean);
        if (result.length >= maxTagsPerDay) break;
      }
    }
    return List.unmodifiable(result);
  }

  static String? sanitizeTag(String raw) {
    // Strip commas/newlines so CSV serialization stays unambiguous.
    final cleaned = raw
        .replaceAll(',', ' ')
        .replaceAll('\n', ' ')
        .replaceAll('\r', ' ')
        .trim();
    if (cleaned.isEmpty) return null;
    final builtIn = BuiltInDayTag.tryFromKey(cleaned);
    if (builtIn != null) return builtIn.key;
    if (cleaned.length > maxTagLength) {
      return cleaned.substring(0, maxTagLength).trim();
    }
    return cleaned;
  }
}
