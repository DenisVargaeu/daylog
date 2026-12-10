import 'package:flutter/material.dart';

/// Supported physical activity categories.
enum ActivityType {
  walk('walk', 'Walk', Icons.directions_walk_rounded),
  run('run', 'Run', Icons.directions_run_rounded),
  cycle('cycle', 'Cycling', Icons.directions_bike_rounded),
  strength('strength', 'Strength', Icons.fitness_center_rounded),
  yoga('yoga', 'Yoga', Icons.self_improvement_rounded),
  swim('swim', 'Swimming', Icons.pool_rounded),
  stretch('stretch', 'Mobility', Icons.accessibility_new_rounded),
  hike('hike', 'Hike', Icons.terrain_rounded),
  sport('sport', 'Sport', Icons.sports_tennis_rounded),
  other('other', 'Other', Icons.bolt_rounded);

  const ActivityType(this.key, this.label, this.icon);

  final String key;
  final String label;
  final IconData icon;

  static ActivityType fromKey(String key) {
    for (final type in values) {
      if (type.key == key) return type;
    }
    return ActivityType.other;
  }
}

/// Optional perceived exertion level for a physical activity session.
enum ActivityIntensity {
  light(1, 'Light'),
  moderate(2, 'Moderate'),
  vigorous(3, 'Vigorous');

  const ActivityIntensity(this.level, this.label);

  final int level;
  final String label;

  static ActivityIntensity? fromLevel(int? level) {
    if (level == null) return null;
    for (final item in values) {
      if (item.level == level) return item;
    }
    return null;
  }
}
