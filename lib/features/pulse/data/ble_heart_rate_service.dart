import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bluetooth Low Energy Heart Rate (`0x180D`) status reported by Android.
@immutable
class BleHrStatus {
  const BleHrStatus({
    this.supported = false,
    this.bluetoothEnabled = false,
    this.hasPermission = false,
    this.isScanning = false,
    this.connectionState = 'disconnected',
    this.connectedDeviceName,
    this.connectedDeviceAddress,
  });

  factory BleHrStatus.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return const BleHrStatus();
    return BleHrStatus(
      supported: map['supported'] == true,
      bluetoothEnabled: map['bluetoothEnabled'] == true,
      hasPermission: map['hasPermission'] == true,
      isScanning: map['isScanning'] == true,
      connectionState: (map['connectionState'] as String?) ?? 'disconnected',
      connectedDeviceName: map['connectedDeviceName'] as String?,
      connectedDeviceAddress: map['connectedDeviceAddress'] as String?,
    );
  }

  final bool supported;
  final bool bluetoothEnabled;
  final bool hasPermission;
  final bool isScanning;
  final String connectionState;
  final String? connectedDeviceName;
  final String? connectedDeviceAddress;
}

/// Discovered or bonded BLE device that may broadcast Heart Rate (`0x180D`).
@immutable
class BleHrDevice {
  const BleHrDevice({
    required this.address,
    required this.name,
    required this.rssi,
    this.advertisesHrService = false,
    this.isBonded = false,
  });

  factory BleHrDevice.fromMap(Map<dynamic, dynamic> map) {
    return BleHrDevice(
      address: (map['address'] as String?) ?? '',
      name: (map['name'] as String?) ?? 'Heart Rate Monitor',
      rssi: (map['rssi'] as num?)?.toInt() ?? -70,
      advertisesHrService: map['advertisesHrService'] == true,
      isBonded: map['isBonded'] == true,
    );
  }

  final String address;
  final String name;
  final int rssi;
  final bool advertisesHrService;
  final bool isBonded;
}

/// Event streamed from Android's `BleHeartRateManager`.
@immutable
sealed class BleHrEvent {
  const BleHrEvent();

  static BleHrEvent? fromMap(Map<dynamic, dynamic> map) {
    final type = map['type'] as String?;
    switch (type) {
      case 'devices':
        final rawList = (map['devices'] as List<dynamic>?) ?? const [];
        final devices = [
          for (final item in rawList)
            if (item is Map) BleHrDevice.fromMap(item),
        ];
        return BleHrDevicesEvent(
          isScanning: map['isScanning'] == true,
          devices: devices,
        );
      case 'connection':
        return BleHrConnectionEvent(
          state: (map['state'] as String?) ?? 'disconnected',
          deviceName: map['deviceName'] as String?,
          deviceAddress: map['deviceAddress'] as String?,
          error: map['error'] as String?,
        );
      case 'heartRate':
        final bpm = (map['bpm'] as num?)?.toInt();
        if (bpm == null) return null;
        return BleHrMeasurementEvent(
          bpm: bpm,
          timestampMs: (map['timestampMs'] as num?)?.toInt() ?? 0,
          sensorContact: map['sensorContact'] as bool?,
        );
      case 'scanError':
        return BleHrScanErrorEvent(
          error: (map['error'] as String?) ?? 'scan_failed',
        );
      default:
        return null;
    }
  }
}

class BleHrDevicesEvent extends BleHrEvent {
  const BleHrDevicesEvent({
    required this.isScanning,
    required this.devices,
  });

  final bool isScanning;
  final List<BleHrDevice> devices;
}

class BleHrConnectionEvent extends BleHrEvent {
  const BleHrConnectionEvent({
    required this.state,
    this.deviceName,
    this.deviceAddress,
    this.error,
  });

  final String state;
  final String? deviceName;
  final String? deviceAddress;
  final String? error;
}

class BleHrMeasurementEvent extends BleHrEvent {
  const BleHrMeasurementEvent({
    required this.bpm,
    required this.timestampMs,
    this.sensorContact,
  });

  final int bpm;
  final int timestampMs;
  final bool? sensorContact;
}

class BleHrScanErrorEvent extends BleHrEvent {
  const BleHrScanErrorEvent({required this.error});

  final String error;
}

/// Pure-Dart Bluetooth SIG `0x2A37` Heart Rate Measurement packet decoder
/// (shared specification mirror for unit-testing 8-bit & 16-bit BLE packets).
abstract final class BleHeartRatePacketDecoder {
  static ({int bpm, bool? sensorContact})? decode(List<int> bytes) {
    if (bytes.length < 2) return null;
    final flags = bytes[0] & 0xFF;
    final is16Bit = (flags & 0x01) != 0;
    final int bpm;
    if (is16Bit) {
      if (bytes.length < 3) return null;
      bpm = (bytes[1] & 0xFF) | ((bytes[2] & 0xFF) << 8);
    } else {
      bpm = bytes[1] & 0xFF;
    }
    if (bpm < 25 || bpm > 240) return null;

    final contactBits = (flags >> 1) & 0x03;
    final bool? contact = switch (contactBits) {
      2 => false,
      3 => true,
      _ => null,
    };
    return (bpm: bpm, sensorContact: contact);
  }
}

/// Flutter bridge to Android's native `BleHeartRateManager` (`0x180D`).
class BleHeartRateService {
  static const MethodChannel _methodChannel =
      MethodChannel('com.daylog.daylog/ble_hr');
  static const EventChannel _eventChannel =
      EventChannel('com.daylog.daylog/ble_hr_stream');

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<BleHrStatus> getStatus() async {
    if (!_isAndroid) return const BleHrStatus();
    try {
      final raw = await _methodChannel.invokeMethod<dynamic>('getStatus');
      if (raw is Map) return BleHrStatus.fromMap(raw);
      return const BleHrStatus();
    } catch (_) {
      return const BleHrStatus();
    }
  }

  Future<bool> requestPermission() async {
    if (!_isAndroid) return false;
    try {
      final ok = await _methodChannel.invokeMethod<bool>('requestPermission');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<({bool started, String? error})> startScan() async {
    if (!_isAndroid) return (started: false, error: 'ble_unsupported');
    try {
      final raw = await _methodChannel.invokeMethod<dynamic>('startScan');
      if (raw is Map) {
        return (
          started: raw['started'] == true,
          error: raw['error'] as String?
        );
      }
      return (started: false, error: 'unknown');
    } catch (e) {
      return (started: false, error: e.toString());
    }
  }

  Future<void> stopScan() async {
    if (!_isAndroid) return;
    try {
      await _methodChannel.invokeMethod<void>('stopScan');
    } catch (_) {}
  }

  Future<({bool started, String? error})> connect({
    required String address,
    String? name,
  }) async {
    if (!_isAndroid) return (started: false, error: 'ble_unsupported');
    try {
      final raw = await _methodChannel.invokeMethod<dynamic>(
        'connect',
        {'address': address, 'name': name},
      );
      if (raw is Map) {
        return (
          started: raw['started'] == true,
          error: raw['error'] as String?
        );
      }
      return (started: false, error: 'unknown');
    } catch (e) {
      return (started: false, error: e.toString());
    }
  }

  Future<void> disconnect() async {
    if (!_isAndroid) return;
    try {
      await _methodChannel.invokeMethod<void>('disconnect');
    } catch (_) {}
  }

  Future<bool> openBluetoothSettings() async {
    if (!_isAndroid) return false;
    try {
      final ok =
          await _methodChannel.invokeMethod<bool>('openBluetoothSettings');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Stream<BleHrEvent> eventStream() {
    if (!_isAndroid) return const Stream.empty();
    return _eventChannel
        .receiveBroadcastStream()
        .map((raw) {
          if (raw is Map) return BleHrEvent.fromMap(raw);
          return null;
        })
        .where((e) => e != null)
        .cast<BleHrEvent>();
  }
}
