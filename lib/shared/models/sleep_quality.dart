import 'package:flutter/material.dart';

/// Subjective 5-point sleep quality scale stored as 1..5 in SQLite.
enum SleepQuality {
  restless(1, 'Restless', Icons.nights_stay_outlined),
  fair(2, 'Light', Icons.bedtime_outlined),
  okay(3, 'Okay', Icons.bedtime_rounded),
  good(4, 'Good', Icons.dark_mode_rounded),
  restorative(5, 'Restorative', Icons.auto_awesome_rounded);

  const SleepQuality(this.score, this.label, this.icon);

  final int score;
  final String label;
  final IconData icon;

  static SleepQuality? fromScore(int? score) {
    if (score == null) return null;
    for (final q in values) {
      if (q.score == score) return q;
    }
    return null;
  }
}
