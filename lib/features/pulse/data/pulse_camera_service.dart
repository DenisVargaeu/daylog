import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Hardware & permission status reported by Android's native Camera2 PPG bridge.
@immutable
class PulseCameraStatus {
  const PulseCameraStatus({
    this.supported = false,
    this.hasFlash = false,
    this.hasPermission = false,
    this.isCapturing = false,
  });

  factory PulseCameraStatus.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return const PulseCameraStatus();
    return PulseCameraStatus(
      supported: map['supported'] == true,
      hasFlash: map['hasFlash'] == true,
      hasPermission: map['hasPermission'] == true,
      isCapturing: map['isCapturing'] == true,
    );
  }

  final bool supported;
  final bool hasFlash;
  final bool hasPermission;
  final bool isCapturing;
}

/// Raw numeric RGB average emitted for a single camera frame (no image stored).
@immutable
class PulseCameraFrame {
  const PulseCameraFrame({
    required this.timestampMs,
    required this.red,
    required this.green,
    required this.blue,
    required this.fingerDetected,
  });

  factory PulseCameraFrame.fromMap(Map<dynamic, dynamic> map) {
    return PulseCameraFrame(
      timestampMs: (map['timestampMs'] as num?)?.toInt() ?? 0,
      red: (map['red'] as num?)?.toDouble() ?? 0.0,
      green: (map['green'] as num?)?.toDouble() ?? 0.0,
      blue: (map['blue'] as num?)?.toDouble() ?? 0.0,
      fingerDetected: map['fingerDetected'] == true,
    );
  }

  final int timestampMs;
  final double red;
  final double green;
  final double blue;
  final bool fingerDetected;
}

/// Flutter bridge to Android's native `PulseCameraManager` (Camera2 + Torch).
class PulseCameraService {
  static const MethodChannel _methodChannel =
      MethodChannel('com.daylog.daylog/pulse');
  static const EventChannel _eventChannel =
      EventChannel('com.daylog.daylog/pulse_stream');

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<PulseCameraStatus> getStatus() async {
    if (!_isAndroid) return const PulseCameraStatus();
    try {
      final raw = await _methodChannel.invokeMethod<dynamic>('getStatus');
      if (raw is Map) {
        return PulseCameraStatus.fromMap(raw);
      }
      return const PulseCameraStatus();
    } catch (_) {
      return const PulseCameraStatus();
    }
  }

  Future<bool> requestPermission() async {
    if (!_isAndroid) return false;
    try {
      final granted =
          await _methodChannel.invokeMethod<bool>('requestPermission');
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<({bool started, String? error})> startCapture() async {
    if (!_isAndroid) return (started: false, error: 'unsupported');
    try {
      final raw = await _methodChannel.invokeMethod<dynamic>('startCapture');
      if (raw is Map) {
        return (
          started: raw['started'] == true,
          error: raw['error'] as String?,
        );
      }
      return (started: false, error: 'unknown');
    } catch (e) {
      return (started: false, error: e.toString());
    }
  }

  Future<void> stopCapture() async {
    if (!_isAndroid) return;
    try {
      await _methodChannel.invokeMethod<void>('stopCapture');
    } catch (_) {
      // Safe no-op on shutdown or headless test environments.
    }
  }

  Future<bool> openAppSettings() async {
    if (!_isAndroid) return false;
    try {
      final ok = await _methodChannel.invokeMethod<bool>('openAppSettings');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Stream<PulseCameraFrame> frameStream() {
    if (!_isAndroid) return const Stream.empty();
    return _eventChannel.receiveBroadcastStream().map((event) {
      if (event is Map) {
        return PulseCameraFrame.fromMap(event);
      }
      return const PulseCameraFrame(
        timestampMs: 0,
        red: 0,
        green: 0,
        blue: 0,
        fingerDetected: false,
      );
    });
  }
}
