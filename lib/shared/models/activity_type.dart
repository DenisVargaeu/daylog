import 'package:flutter/material.dart';

/// Supported physical activity categories with rough reference burn rates.
///
/// Burn rates (`approxKcalPerMinute`) are general non-medical reference
/// estimates for moderate effort and are never exact.
enum ActivityType {
  walk('walk', 'Walk', Icons.directions_walk_rounded, 4.0),
  run('run', 'Run', Icons.directions_run_rounded, 9.5),
  cycle('cycle', 'Cycling', Icons.directions_bike_rounded, 7.5),
  strength('strength', 'Strength', Icons.fitness_center_rounded, 5.5),
  yoga('yoga', 'Yoga', Icons.self_improvement_rounded, 3.0),
  swim('swim', 'Swimming', Icons.pool_rounded, 8.0),
  stretch('stretch', 'Mobility', Icons.accessibility_new_rounded, 2.5),
  hike('hike', 'Hike', Icons.terrain_rounded, 6.5),
  sport('sport', 'Sport', Icons.sports_tennis_rounded, 7.0),
  breathing('breathing', 'Breathing', Icons.air_rounded, 1.2),
  other('other', 'Other', Icons.bolt_rounded, 5.0);

  const ActivityType(
    this.key,
    this.label,
    this.icon,
    this.approxKcalPerMinute,
  );

  final String key;
  final String label;
  final IconData icon;

  /// Reference body weight (kg) that [approxKcalPerMinute] is calibrated for.
  static const double referenceWeightKg = 70.0;

  /// Rough reference estimate (kcal/min) at moderate effort for a 70 kg person.
  final double approxKcalPerMinute;

  /// Computes a rough kcal/min rate, optionally scaled by the user's logged
  /// body weight (standard MET linear mass scaling, clamped to 25–250 kg).
  double kcalPerMinute({
    ActivityIntensity? intensity,
    double? weightKg,
  }) {
    final multiplier = intensity?.calorieMultiplier ?? 1.0;
    final weightScale = weightKg != null
        ? weightKg.clamp(25.0, 250.0) / referenceWeightKg
        : 1.0;
    return approxKcalPerMinute * multiplier * weightScale;
  }

  /// Computes a rough approximate energy burn estimate for [durationMinutes].
  int estimateCalories(
    int durationMinutes, {
    ActivityIntensity? intensity,
    double? weightKg,
  }) {
    if (durationMinutes <= 0) return 0;
    return (kcalPerMinute(intensity: intensity, weightKg: weightKg) *
            durationMinutes)
        .round();
  }

  static ActivityType fromKey(String key) {
    for (final type in values) {
      if (type.key == key) return type;
    }
    return ActivityType.other;
  }
}

/// Optional perceived exertion level for a physical activity session.
enum ActivityIntensity {
  light(1, 'Light', 0.75),
  moderate(2, 'Moderate', 1.0),
  vigorous(3, 'Vigorous', 1.3);

  const ActivityIntensity(this.level, this.label, this.calorieMultiplier);

  final int level;
  final String label;
  final double calorieMultiplier;

  static ActivityIntensity? fromLevel(int? level) {
    if (level == null) return null;
    for (final item in values) {
      if (item.level == level) return item;
    }
    return null;
  }
}
