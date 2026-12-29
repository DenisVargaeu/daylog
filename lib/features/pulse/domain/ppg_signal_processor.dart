import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Immutable live snapshot emitted by [PpgSignalProcessor] for each incoming
/// camera frame.
@immutable
class PpgSnapshot {
  const PpgSnapshot({
    required this.fingerDetected,
    required this.isCalibrating,
    required this.progress,
    required this.signalQuality,
    required this.waveform,
    this.currentBpm,
    this.finalBpm,
    this.beatDetected = false,
    this.isComplete = false,
  });

  static const PpgSnapshot idle = PpgSnapshot(
    fingerDetected: false,
    isCalibrating: false,
    progress: 0,
    signalQuality: 0,
    waveform: [],
  );

  final bool fingerDetected;
  final bool isCalibrating;

  /// Measurement progress from `0.0` to `1.0` across the 15-second capture.
  final double progress;

  /// Periodicity confidence in `0.0..1.0` derived from autocorrelation.
  final double signalQuality;

  /// Normalized bandpass-filtered PPG waveform samples (`-1.0..+1.0`).
  final List<double> waveform;

  /// Live smoothed BPM estimate once enough steady signal is collected.
  final int? currentBpm;

  /// Final settled BPM when [isComplete] becomes `true`.
  final int? finalBpm;

  /// True on frames where a fresh systolic pulse peak is detected.
  final bool beatDetected;

  /// True once the full measurement window completes with a valid BPM.
  final bool isComplete;
}

class _RawSample {
  const _RawSample({
    required this.timestampMs,
    required this.red,
    required this.green,
  });

  final int timestampMs;
  final double red;
  final double green;
}

/// Pure-Dart offline optical photoplethysmography (PPG) signal processor.
///
/// Pipeline:
/// 1. Waits ~1.2 s after fingertip contact for camera auto-exposure to settle.
/// 2. Automatically falls back from red to green channel if the torch clips red.
/// 3. Resamples the sliding 8-second window uniformly at 30 Hz.
/// 4. Applies zero-phase bandpass filtering (~0.65–3.5 Hz) to remove breathing
///    drift and high-frequency sensor noise.
/// 5. Estimates heart rate via normalized autocorrelation with fundamental-lag
///    selection and parabolic sub-sample interpolation (resistant to dicrotic
///    notch doubling and harmonic halving).
class PpgSignalProcessor {
  PpgSignalProcessor({
    this.calibrationMs = 1200,
    this.measurementDurationMs = 15000,
    this.minAnalysisWindowMs = 3600,
    this.maxAnalysisWindowMs = 8500,
    this.resampleHz = 30.0,
    this.minBpm = 42,
    this.maxBpm = 185,
  });

  final int calibrationMs;
  final int measurementDurationMs;
  final int minAnalysisWindowMs;
  final int maxAnalysisWindowMs;
  final double resampleHz;
  final int minBpm;
  final int maxBpm;

  final List<_RawSample> _samples = [];
  final List<double> _recentEstimates = [];
  final List<double> _allConfidentEstimates = [];
  final List<double> _displayWave = [];

  int? _fingerContactStartMs;
  int? _fingerLostStartMs;
  int _lastAnalyzeMs = 0;
  int _lastBeatMs = 0;
  double _prevWave = 0;
  double _prevPrevWave = 0;
  double _runningAbsMax = 0.5;
  double _lastQuality = 0;
  int? _currentBpm;
  int? _finalBpm;
  bool _isComplete = false;

  void reset() {
    _samples.clear();
    _recentEstimates.clear();
    _allConfidentEstimates.clear();
    _displayWave.clear();
    _fingerContactStartMs = null;
    _fingerLostStartMs = null;
    _lastAnalyzeMs = 0;
    _lastBeatMs = 0;
    _prevWave = 0;
    _prevPrevWave = 0;
    _runningAbsMax = 0.5;
    _lastQuality = 0;
    _currentBpm = null;
    _finalBpm = null;
    _isComplete = false;
  }

  /// Processes one numeric RGB camera sample and returns an updated snapshot.
  PpgSnapshot addSample({
    required int timestampMs,
    required double red,
    required double green,
    required double blue,
    required bool fingerDetected,
  }) {
    if (_isComplete) {
      return PpgSnapshot(
        fingerDetected: fingerDetected,
        isCalibrating: false,
        progress: 1.0,
        signalQuality: _lastQuality,
        waveform: List<double>.unmodifiable(_displayWave),
        currentBpm: _finalBpm ?? _currentBpm,
        finalBpm: _finalBpm,
        isComplete: true,
      );
    }

    if (!fingerDetected) {
      _fingerLostStartMs ??= timestampMs;
      // Allow brief <900 ms micro-slips without wiping the whole measurement.
      if (timestampMs - _fingerLostStartMs! >= 900) {
        reset();
      }
      return PpgSnapshot(
        fingerDetected: false,
        isCalibrating: false,
        progress: _progressFor(timestampMs),
        signalQuality: 0,
        waveform: List<double>.unmodifiable(_displayWave),
        currentBpm: _currentBpm,
      );
    }

    _fingerLostStartMs = null;
    _fingerContactStartMs ??= timestampMs;

    final elapsedSinceContact = timestampMs - _fingerContactStartMs!;
    if (elapsedSinceContact < calibrationMs) {
      return const PpgSnapshot(
        fingerDetected: true,
        isCalibrating: true,
        progress: 0,
        signalQuality: 0,
        waveform: [],
      );
    }

    // Keep monotonically increasing timestamps.
    if (_samples.isNotEmpty && timestampMs <= _samples.last.timestampMs) {
      return _buildSnapshot(beatDetected: false, timestampMs: timestampMs);
    }

    _samples.add(_RawSample(timestampMs: timestampMs, red: red, green: green));

    // Trim buffer older than maxAnalysisWindowMs + 1.5s margin.
    final cutoffMs = timestampMs - maxAnalysisWindowMs - 1500;
    while (_samples.length > 10 && _samples.first.timestampMs < cutoffMs) {
      _samples.removeAt(0);
    }

    // Update live scrolling waveform trace & real-time beat pulse detector.
    var beatDetected = false;
    final filteredPoint = _computeRealtimeWavePoint();
    if (filteredPoint != null) {
      _runningAbsMax = math.max(
        _runningAbsMax * 0.985,
        math.max(filteredPoint.abs(), 0.05),
      );
      final normalized = (filteredPoint / _runningAbsMax).clamp(-1.0, 1.0);
      _displayWave.add(normalized);
      if (_displayWave.length > 120) {
        _displayWave.removeAt(0);
      }

      // Simple local peak check on normalized waveform (refractory 320 ms).
      if (_prevWave > 0.38 &&
          _prevWave >= _prevPrevWave &&
          _prevWave > normalized &&
          (timestampMs - _lastBeatMs) >= 320) {
        beatDetected = true;
        _lastBeatMs = timestampMs;
      }
      _prevPrevWave = _prevWave;
      _prevWave = normalized;
    }

    // Periodically run autocorrelation BPM estimation (~every 220 ms).
    final validDurationMs = _samples.length >= 2
        ? _samples.last.timestampMs - _samples.first.timestampMs
        : 0;
    if (validDurationMs >= minAnalysisWindowMs &&
        (timestampMs - _lastAnalyzeMs) >= 220) {
      _lastAnalyzeMs = timestampMs;
      _runBpmEstimate();
    }

    final progress = _progressFor(timestampMs);
    if (progress >= 1.0 && _allConfidentEstimates.length >= 3) {
      // Final reading: median of the most stable latter 65% of estimates.
      final startIdx = (_allConfidentEstimates.length * 0.35).floor();
      final stableSlice = _allConfidentEstimates.sublist(startIdx);
      final settled = _median(stableSlice).round().clamp(minBpm, maxBpm);
      _finalBpm = settled;
      _currentBpm = settled;
      _isComplete = true;
    }

    return _buildSnapshot(beatDetected: beatDetected, timestampMs: timestampMs);
  }

  double _progressFor(int timestampMs) {
    final start = _fingerContactStartMs;
    if (start == null) return 0;
    final activeMs = timestampMs - start - calibrationMs;
    if (activeMs <= 0) return 0;
    return (activeMs / measurementDurationMs).clamp(0.0, 1.0);
  }

  PpgSnapshot _buildSnapshot({
    required bool beatDetected,
    required int timestampMs,
  }) {
    return PpgSnapshot(
      fingerDetected: true,
      isCalibrating: false,
      progress: _isComplete ? 1.0 : _progressFor(timestampMs),
      signalQuality: _lastQuality,
      waveform: List<double>.unmodifiable(_displayWave),
      currentBpm: _finalBpm ?? _currentBpm,
      finalBpm: _finalBpm,
      beatDetected: beatDetected,
      isComplete: _isComplete,
    );
  }

  /// Picks inverted red normally, falling back to inverted green if the rear
  /// flash clips the red channel near 255.
  bool _shouldUseGreenChannel() {
    if (_samples.length < 20) return false;
    final tail = _samples.length > 60
        ? _samples.sublist(_samples.length - 60)
        : _samples;
    var meanR = 0.0;
    var meanG = 0.0;
    for (final s in tail) {
      meanR += s.red;
      meanG += s.green;
    }
    meanR /= tail.length;
    meanG /= tail.length;

    if (meanR < 250.5) return false;

    var varR = 0.0;
    var varG = 0.0;
    for (final s in tail) {
      final dr = s.red - meanR;
      final dg = s.green - meanG;
      varR += dr * dr;
      varG += dg * dg;
    }
    final stdR = math.sqrt(varR / tail.length);
    final stdG = math.sqrt(varG / tail.length);
    return stdR < 0.25 && stdG > 0.15 && meanG < 248.0;
  }

  double? _computeRealtimeWavePoint() {
    if (_samples.length < 18) return null;
    final useGreen = _shouldUseGreenChannel();
    final n = _samples.length;
    // Short 3-sample smoothing minus 21-sample baseline mean (inverted for PPG).
    final smoothCount = math.min(3, n);
    var shortSum = 0.0;
    for (var i = n - smoothCount; i < n; i++) {
      shortSum += useGreen ? _samples[i].green : _samples[i].red;
    }
    final shortMean = shortSum / smoothCount;

    final baseCount = math.min(22, n);
    var baseSum = 0.0;
    for (var i = n - baseCount; i < n; i++) {
      baseSum += useGreen ? _samples[i].green : _samples[i].red;
    }
    final baseMean = baseSum / baseCount;

    return -(shortMean - baseMean);
  }

  void _runBpmEstimate() {
    if (_samples.length < 40) return;

    final endMs = _samples.last.timestampMs;
    final startMs = math.max(
      _samples.first.timestampMs,
      endMs - maxAnalysisWindowMs,
    );
    final spanMs = endMs - startMs;
    if (spanMs < minAnalysisWindowMs) return;

    final useGreen = _shouldUseGreenChannel();
    final stepMs = 1000.0 / resampleHz;
    final count = (spanMs / stepMs).floor();
    if (count < 90) return;

    // 1. Uniform resampling via linear interpolation.
    final uniform = List<double>.filled(count, 0.0);
    var srcIdx = 0;
    for (var i = 0; i < count; i++) {
      final t = startMs + i * stepMs;
      while (srcIdx < _samples.length - 2 &&
          _samples[srcIdx + 1].timestampMs < t) {
        srcIdx++;
      }
      final a = _samples[srcIdx];
      final b = _samples[math.min(srcIdx + 1, _samples.length - 1)];
      final va = useGreen ? -a.green : -a.red;
      final vb = useGreen ? -b.green : -b.red;
      final dt = b.timestampMs - a.timestampMs;
      if (dt <= 0) {
        uniform[i] = va;
      } else {
        final frac = ((t - a.timestampMs) / dt).clamp(0.0, 1.0);
        uniform[i] = va + (vb - va) * frac;
      }
    }

    // 2. Bandpass filter: subtract 0.75 s moving average (high-pass), then
    // apply two 3-sample moving-average passes (low-pass).
    final hpHalf = (0.37 * resampleHz).round();
    final detrended = List<double>.filled(count, 0.0);
    for (var i = 0; i < count; i++) {
      final lo = math.max(0, i - hpHalf);
      final hi = math.min(count - 1, i + hpHalf);
      var sum = 0.0;
      for (var j = lo; j <= hi; j++) {
        sum += uniform[j];
      }
      detrended[i] = uniform[i] - sum / (hi - lo + 1);
    }

    final smooth1 = _smoothBox(detrended, 1);
    final filtered = _smoothBox(smooth1, 1);

    // Trim edges affected by filter boundary transients.
    final margin = math.min(hpHalf, count ~/ 6);
    final sig = filtered.sublist(margin, count - margin);
    final m = sig.length;
    if (m < 75) return;

    // Guard against flatline / zero-variance signal.
    var energy = 0.0;
    for (final v in sig) {
      energy += v * v;
    }
    if (energy < 1e-6) {
      _lastQuality = 0;
      return;
    }

    // 3. Normalized autocorrelation across physiological BPM lags.
    final lagMin = math.max(2, (60.0 * resampleHz / maxBpm).floor());
    final lagMax = math.min(m ~/ 2, (60.0 * resampleHz / minBpm).ceil());
    if (lagMax <= lagMin + 2) return;

    final ac = <int, double>{};
    var globalMax = -1.0;
    for (var lag = lagMin - 1; lag <= lagMax + 1; lag++) {
      if (lag < 1 || lag >= m) continue;
      var num = 0.0;
      var denA = 0.0;
      var denB = 0.0;
      final limit = m - lag;
      for (var i = 0; i < limit; i++) {
        final a = sig[i];
        final b = sig[i + lag];
        num += a * b;
        denA += a * a;
        denB += b * b;
      }
      final denom = math.sqrt(denA * denB);
      final r = denom > 1e-9 ? num / denom : 0.0;
      ac[lag] = r;
      if (lag >= lagMin && lag <= lagMax && r > globalMax) {
        globalMax = r;
      }
    }

    _lastQuality = globalMax.clamp(0.0, 1.0);
    if (globalMax < 0.28) return;

    // 4. Pick the shortest local peak >= 84% of globalMax (fundamental period).
    int? chosenLag;
    final threshold = math.max(0.28, globalMax * 0.84);
    for (var lag = lagMin; lag <= lagMax; lag++) {
      final cur = ac[lag] ?? -1.0;
      final prev = ac[lag - 1] ?? -1.0;
      final next = ac[lag + 1] ?? -1.0;
      if (cur >= threshold && cur >= prev && cur > next) {
        chosenLag = lag;
        break;
      }
    }

    if (chosenLag == null) {
      // Fallback to argmax inside [lagMin, lagMax].
      var bestLag = lagMin;
      var bestVal = -1.0;
      for (var lag = lagMin; lag <= lagMax; lag++) {
        final v = ac[lag] ?? -1.0;
        if (v > bestVal) {
          bestVal = v;
          bestLag = lag;
        }
      }
      chosenLag = bestLag;
    }

    // 5. Parabolic interpolation around chosenLag for sub-sample precision.
    final y0 = ac[chosenLag - 1] ?? ac[chosenLag]!;
    final y1 = ac[chosenLag]!;
    final y2 = ac[chosenLag + 1] ?? ac[chosenLag]!;
    final denom = y0 - 2 * y1 + y2;
    final delta =
        denom.abs() > 1e-9 ? (0.5 * (y0 - y2) / denom).clamp(-0.5, 0.5) : 0.0;
    final exactLag = chosenLag + delta;

    final bpm = 60.0 * resampleHz / exactLag;
    if (bpm < minBpm || bpm > maxBpm) return;

    _recentEstimates.add(bpm);
    if (_recentEstimates.length > 7) {
      _recentEstimates.removeAt(0);
    }
    if (globalMax >= 0.32) {
      _allConfidentEstimates.add(bpm);
    }
    _currentBpm = _median(_recentEstimates).round().clamp(minBpm, maxBpm);
  }

  static List<double> _smoothBox(List<double> input, int halfWidth) {
    final n = input.length;
    final out = List<double>.filled(n, 0.0);
    for (var i = 0; i < n; i++) {
      final lo = math.max(0, i - halfWidth);
      final hi = math.min(n - 1, i + halfWidth);
      var sum = 0.0;
      for (var j = lo; j <= hi; j++) {
        sum += input[j];
      }
      out[i] = sum / (hi - lo + 1);
    }
    return out;
  }

  static double _median(List<double> values) {
    if (values.isEmpty) return 0;
    final sorted = List<double>.of(values)..sort();
    final mid = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[mid];
    return (sorted[mid - 1] + sorted[mid]) / 2.0;
  }
}
