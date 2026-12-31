import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Individual phase within a guided breathing cycle.
enum BreathingPhaseType {
  inhale,
  inhaleTopUp,
  holdIn,
  exhale,
  holdOut,
}

/// One timed step inside a [BreathingTechnique] cadence.
@immutable
class BreathingPhaseStep {
  const BreathingPhaseStep(this.type, this.seconds);

  final BreathingPhaseType type;
  final int seconds;

  int get durationMs => seconds * 1000;
}

/// Curated 100% offline evidence-informed breathing cadences (calm, non-medical).
enum BreathingTechnique {
  box(
    key: 'box',
    cadenceLabel: '4 · 4 · 4 · 4',
    steps: [
      BreathingPhaseStep(BreathingPhaseType.inhale, 4),
      BreathingPhaseStep(BreathingPhaseType.holdIn, 4),
      BreathingPhaseStep(BreathingPhaseType.exhale, 4),
      BreathingPhaseStep(BreathingPhaseType.holdOut, 4),
    ],
  ),
  relax478(
    key: 'relax478',
    cadenceLabel: '4 · 7 · 8',
    steps: [
      BreathingPhaseStep(BreathingPhaseType.inhale, 4),
      BreathingPhaseStep(BreathingPhaseType.holdIn, 7),
      BreathingPhaseStep(BreathingPhaseType.exhale, 8),
    ],
  ),
  coherent(
    key: 'coherent',
    cadenceLabel: '5 · 5',
    steps: [
      BreathingPhaseStep(BreathingPhaseType.inhale, 5),
      BreathingPhaseStep(BreathingPhaseType.exhale, 5),
    ],
  ),
  physiologicalSigh(
    key: 'sigh',
    cadenceLabel: '3 + 1 · 6',
    steps: [
      BreathingPhaseStep(BreathingPhaseType.inhale, 3),
      BreathingPhaseStep(BreathingPhaseType.inhaleTopUp, 1),
      BreathingPhaseStep(BreathingPhaseType.exhale, 6),
    ],
  );

  const BreathingTechnique({
    required this.key,
    required this.cadenceLabel,
    required this.steps,
  });

  final String key;
  final String cadenceLabel;
  final List<BreathingPhaseStep> steps;

  int get cycleDurationSeconds =>
      steps.fold<int>(0, (sum, step) => sum + step.seconds);

  int get cycleDurationMs => cycleDurationSeconds * 1000;

  /// Supported preset session durations in minutes.
  static const List<int> presetDurationsMinutes = [1, 2, 3, 5];

  /// Computes a deterministic breathing state snapshot for any [elapsedMs]
  /// within a session of [totalDurationSeconds].
  BreathingTickSnapshot evaluate({
    required int elapsedMs,
    required int totalDurationSeconds,
  }) {
    final totalMs = math.max(1000, totalDurationSeconds * 1000);
    final clampedMs = elapsedMs.clamp(0, totalMs);
    final isComplete = clampedMs >= totalMs;
    final cycleMs = cycleDurationMs;
    final completedCycles = clampedMs ~/ cycleMs;
    final inCycleMs = isComplete ? 0 : (clampedMs % cycleMs);

    var cursor = 0;
    var stepIndex = 0;
    var activeStep = steps.first;
    var stepElapsedMs = 0;

    for (var i = 0; i < steps.length; i++) {
      final step = steps[i];
      if (inCycleMs < cursor + step.durationMs || i == steps.length - 1) {
        stepIndex = i;
        activeStep = step;
        stepElapsedMs = (inCycleMs - cursor).clamp(0, step.durationMs);
        break;
      }
      cursor += step.durationMs;
    }

    final rawProgress = activeStep.durationMs > 0
        ? (stepElapsedMs / activeStep.durationMs).clamp(0.0, 1.0)
        : 0.0;
    final eased = _smoothStep(rawProgress);

    final hasTopUp = steps.any((s) => s.type == BreathingPhaseType.inhaleTopUp);
    final double orbExpansion = switch (activeStep.type) {
      BreathingPhaseType.inhale => hasTopUp ? (eased * 0.80) : eased,
      BreathingPhaseType.inhaleTopUp => 0.80 + (eased * 0.20),
      BreathingPhaseType.holdIn => 1.0,
      BreathingPhaseType.exhale => 1.0 - eased,
      BreathingPhaseType.holdOut => 0.0,
    };

    final remainingStepMs = math.max(0, activeStep.durationMs - stepElapsedMs);
    final remainingStepSeconds =
        isComplete ? 0 : math.max(1, (remainingStepMs / 1000).ceil());
    final remainingTotalSeconds =
        math.max(0, ((totalMs - clampedMs) / 1000).ceil());

    return BreathingTickSnapshot(
      phase: activeStep.type,
      stepIndex: stepIndex,
      phaseProgress: rawProgress,
      remainingPhaseSeconds: remainingStepSeconds,
      orbExpansion: isComplete ? 0.25 : orbExpansion.clamp(0.0, 1.0),
      completedCycles: completedCycles,
      overallProgress: (clampedMs / totalMs).clamp(0.0, 1.0),
      elapsedSeconds: clampedMs ~/ 1000,
      remainingTotalSeconds: remainingTotalSeconds,
      isComplete: isComplete,
    );
  }

  static double _smoothStep(double t) {
    final x = t.clamp(0.0, 1.0);
    return x * x * (3.0 - 2.0 * x);
  }
}

/// Immutable real-time snapshot produced by [BreathingTechnique.evaluate].
@immutable
class BreathingTickSnapshot {
  const BreathingTickSnapshot({
    required this.phase,
    required this.stepIndex,
    required this.phaseProgress,
    required this.remainingPhaseSeconds,
    required this.orbExpansion,
    required this.completedCycles,
    required this.overallProgress,
    required this.elapsedSeconds,
    required this.remainingTotalSeconds,
    required this.isComplete,
  });

  final BreathingPhaseType phase;
  final int stepIndex;
  final double phaseProgress;
  final int remainingPhaseSeconds;

  /// Smooth normalized breathing visual expansion (`0.0` contracted -> `1.0` expanded).
  final double orbExpansion;
  final int completedCycles;
  final double overallProgress;
  final int elapsedSeconds;
  final int remainingTotalSeconds;
  final bool isComplete;
}

/// Timestamped live BPM point captured from a connected BLE Heart Rate sensor.
@immutable
class BreathingHrSample {
  const BreathingHrSample({
    required this.elapsedMs,
    required this.bpm,
  });

  final int elapsedMs;
  final int bpm;
}

/// Completed or ended breathing session summary with optional BLE HR metrics.
@immutable
class BreathingSessionSummary {
  const BreathingSessionSummary({
    required this.technique,
    required this.elapsedSeconds,
    required this.completedCycles,
    required this.samples,
    this.startBpm,
    this.endBpm,
    this.minBpm,
    this.maxBpm,
    this.avgBpm,
    this.deviceName,
  });

  factory BreathingSessionSummary.fromSamples({
    required BreathingTechnique technique,
    required int elapsedSeconds,
    required int completedCycles,
    required List<BreathingHrSample> samples,
    String? deviceName,
  }) {
    final valid = samples
        .where((s) => s.bpm >= 30 && s.bpm <= 220)
        .toList(growable: false);

    if (valid.isEmpty) {
      return BreathingSessionSummary(
        technique: technique,
        elapsedSeconds: elapsedSeconds,
        completedCycles: completedCycles,
        samples: const [],
        deviceName: deviceName,
      );
    }

    final startWindow = valid.take(math.min(3, valid.length)).toList();
    final endWindow = valid.skip(math.max(0, valid.length - 3)).toList();

    final startBpm =
        (startWindow.fold<int>(0, (s, e) => s + e.bpm) / startWindow.length)
            .round();
    final endBpm =
        (endWindow.fold<int>(0, (s, e) => s + e.bpm) / endWindow.length)
            .round();
    var minBpm = valid.first.bpm;
    var maxBpm = valid.first.bpm;
    var sum = 0;
    for (final s in valid) {
      if (s.bpm < minBpm) minBpm = s.bpm;
      if (s.bpm > maxBpm) maxBpm = s.bpm;
      sum += s.bpm;
    }
    final avgBpm = (sum / valid.length).round();

    return BreathingSessionSummary(
      technique: technique,
      elapsedSeconds: elapsedSeconds,
      completedCycles: completedCycles,
      samples: valid,
      startBpm: startBpm,
      endBpm: endBpm,
      minBpm: minBpm,
      maxBpm: maxBpm,
      avgBpm: avgBpm,
      deviceName: deviceName,
    );
  }

  final BreathingTechnique technique;
  final int elapsedSeconds;
  final int completedCycles;
  final List<BreathingHrSample> samples;
  final int? startBpm;
  final int? endBpm;
  final int? minBpm;
  final int? maxBpm;
  final int? avgBpm;
  final String? deviceName;

  bool get hasHeartRateData => samples.isNotEmpty && avgBpm != null;

  /// Change in BPM from start to end of the session (negative means calmer).
  int? get bpmDelta =>
      (startBpm != null && endBpm != null) ? (endBpm! - startBpm!) : null;
}
