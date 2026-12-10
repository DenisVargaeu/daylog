import 'package:flutter/material.dart';

/// Neutral 5-point daily mood scale stored as 1..5 in SQLite.
enum MoodLevel {
  veryLow(1, 'Very low', Icons.sentiment_very_dissatisfied_rounded),
  low(2, 'Low', Icons.sentiment_dissatisfied_rounded),
  neutral(3, 'Steady', Icons.sentiment_neutral_rounded),
  good(4, 'Good', Icons.sentiment_satisfied_rounded),
  great(5, 'Great', Icons.sentiment_very_satisfied_rounded);

  const MoodLevel(this.score, this.label, this.icon);

  final int score;
  final String label;
  final IconData icon;

  static MoodLevel? fromScore(int? score) {
    if (score == null) return null;
    for (final level in values) {
      if (level.score == score) return level;
    }
    return null;
  }

  /// Semantic tonal accent derived from the active [ColorScheme].
  Color accentColor(ColorScheme scheme) {
    return switch (this) {
      MoodLevel.veryLow => scheme.error,
      MoodLevel.low => scheme.tertiary,
      MoodLevel.neutral => scheme.outline,
      MoodLevel.good => scheme.secondary,
      MoodLevel.great => scheme.primary,
    };
  }
}
