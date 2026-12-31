import 'dart:async';
import 'dart:math' as math;

import 'package:daylog/core/database/app_database.dart';
import 'package:daylog/core/database/database_provider.dart';
import 'package:daylog/core/utils/unit_converter.dart';
import 'package:daylog/features/journal/data/journal_repository.dart';
import 'package:daylog/features/journal/presentation/journal_screen.dart';
import 'package:daylog/features/pulse/data/ble_heart_rate_service.dart';
import 'package:daylog/features/pulse/data/pulse_camera_service.dart';
import 'package:daylog/features/pulse/domain/ppg_signal_processor.dart';
import 'package:daylog/features/pulse/presentation/pulse_screen.dart';
import 'package:daylog/features/settings/data/backup_service.dart';
import 'package:daylog/features/settings/data/preferences_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Generates a realistic synthetic PPG red-channel trace with:
/// - primary systolic peak at [bpm]
/// - secondary dicrotic notch harmonic (tests anti-doubling)
/// - slow respiratory baseline drift (~0.25 Hz)
/// - small high-frequency sensor noise
double _syntheticPpgValue({
  required double timeSec,
  required double bpm,
  double baseline = 185.0,
  double amplitude = 2.4,
}) {
  final freq = bpm / 60.0;
  final phase = 2 * math.pi * freq * timeSec;
  // Systolic + dicrotic notch shape (inverted in red intensity due to absorption)
  final pulsatile = math.sin(phase) + 0.32 * math.sin(2 * phase + 0.9);
  final drift = 1.8 * math.sin(2 * math.pi * 0.22 * timeSec);
  final jitter = 0.14 * math.sin(2 * math.pi * 7.3 * timeSec);
  return baseline - amplitude * pulsatile + drift + jitter;
}

class _FakePulseCameraService extends PulseCameraService {
  _FakePulseCameraService({
    required this.controller,
  });

  final StreamController<PulseCameraFrame> controller;
  final PulseCameraStatus status = const PulseCameraStatus(
    supported: true,
    hasFlash: true,
    hasPermission: true,
  );
  bool started = false;
  bool stopped = false;

  @override
  Future<PulseCameraStatus> getStatus() async => status;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<({bool started, String? error})> startCapture() async {
    started = true;
    return (started: true, error: null);
  }

  @override
  Future<void> stopCapture() async {
    stopped = true;
  }

  @override
  Stream<PulseCameraFrame> frameStream() => controller.stream;
}

class _FakeBleHeartRateService extends BleHeartRateService {
  _FakeBleHeartRateService({required this.controller});

  final StreamController<BleHrEvent> controller;
  bool scanStarted = false;
  String? connectedAddress;

  @override
  Future<BleHrStatus> getStatus() async => const BleHrStatus(
        supported: true,
        bluetoothEnabled: true,
        hasPermission: true,
      );

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<({bool started, String? error})> startScan() async {
    scanStarted = true;
    return (started: true, error: null);
  }

  @override
  Future<void> stopScan() async {}

  @override
  Future<({bool started, String? error})> connect({
    required String address,
    String? name,
  }) async {
    connectedAddress = address;
    return (started: true, error: null);
  }

  @override
  Future<void> disconnect() async {}

  @override
  Stream<BleHrEvent> eventStream() => controller.stream;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
  });

  group('PpgSignalProcessor (offline optical PPG DSP)', () {
    for (final targetBpm in [60, 74, 112]) {
      test('accurately estimates $targetBpm BPM with drift and dicrotic notch',
          () {
        final processor = PpgSignalProcessor();
        PpgSnapshot last = PpgSnapshot.idle;

        // Simulate 16.5 seconds at 30 FPS (1.2s calibration + 15s capture).
        for (var i = 0; i <= 500; i++) {
          final ts = 10000 + (i * 33.333).round();
          final sec = i / 30.0;
          final red = _syntheticPpgValue(
            timeSec: sec,
            bpm: targetBpm.toDouble(),
          );
          last = processor.addSample(
            timestampMs: ts,
            red: red,
            green: 42.0,
            blue: 38.0,
            fingerDetected: true,
          );
        }

        expect(last.isComplete, isTrue);
        expect(last.finalBpm, isNotNull);
        expect(
          (last.finalBpm! - targetBpm).abs(),
          lessThanOrEqualTo(2),
          reason: 'Expected ~$targetBpm BPM, got ${last.finalBpm}',
        );
        expect(last.signalQuality, greaterThan(0.5));
        expect(last.waveform.length, greaterThan(40));
      });
    }

    test('falls back to green channel automatically when red is clipped at 255',
        () {
      final processor = PpgSignalProcessor();
      PpgSnapshot last = PpgSnapshot.idle;

      for (var i = 0; i <= 500; i++) {
        final ts = 20000 + (i * 33.333).round();
        final sec = i / 30.0;
        final greenPulse = _syntheticPpgValue(
          timeSec: sec,
          bpm: 82.0,
          baseline: 120.0,
          amplitude: 2.0,
        );
        last = processor.addSample(
          timestampMs: ts,
          red: 255.0, // Saturated red channel
          green: greenPulse,
          blue: 40.0,
          fingerDetected: true,
        );
      }

      expect(last.isComplete, isTrue);
      expect(last.finalBpm, isNotNull);
      expect((last.finalBpm! - 82).abs(), lessThanOrEqualTo(2));
    });

    test('resets cleanly when finger is lifted for >= 900 ms', () {
      final processor = PpgSignalProcessor();
      for (var i = 0; i < 120; i++) {
        processor.addSample(
          timestampMs: 1000 + i * 33,
          red: _syntheticPpgValue(timeSec: i / 30.0, bpm: 70.0),
          green: 40.0,
          blue: 35.0,
          fingerDetected: true,
        );
      }
      final lifted = processor.addSample(
        timestampMs: 7000,
        red: 90.0,
        green: 85.0,
        blue: 82.0,
        fingerDetected: false,
      );
      expect(lifted.fingerDetected, isFalse);

      final resetSnap = processor.addSample(
        timestampMs: 8100,
        red: 90.0,
        green: 85.0,
        blue: 82.0,
        fingerDetected: false,
      );
      expect(resetSnap.progress, 0.0);
      expect(resetSnap.currentBpm, isNull);
    });
  });

  test('SQLite v9 and JSON Backup v9 round-trip pulseBpm accurately', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = JournalRepository(db);
    final backup = BackupService(db, repo);

    await repo.setPulseBpmForDate('2026-12-29', 66);
    final loaded = await repo.getRecordByDateKey('2026-12-29');
    expect(loaded?.pulseBpm, 66);

    final json = await backup.buildJsonExport();
    expect(
      json,
      contains('"schemaVersion": ${BackupService.currentExportVersion}'),
    );
    expect(json, contains('"pulseBpm": 66'));

    final db2 = AppDatabase(NativeDatabase.memory());
    final repo2 = JournalRepository(db2);
    final backup2 = BackupService(db2, repo2);
    final parsed = backup2.parseJsonExport(json);
    await backup2.applyJsonImport(parsed, replaceExisting: true);

    final restored = await repo2.getRecordByDateKey('2026-12-29');
    expect(restored?.pulseBpm, 66);

    await db.close();
    await db2.close();
  });

  testWidgets(
      'PulseScreen completes synthetic 72 BPM capture and saves to SQLite',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({'daylog_setup_completed': true});
    final sp = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    final controller = StreamController<PulseCameraFrame>.broadcast(sync: true);
    final fakeCamera = _FakePulseCameraService(controller: controller);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp(
          home: PulseScreen(cameraService: fakeCamera),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap Start 15s pulse check
    final startBtn = find.text('Start 15s pulse check');
    await tester.ensureVisible(startBtn);
    await tester.tap(startBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(fakeCamera.started, isTrue);

    // Feed 16.5s of synthetic 72 BPM frames
    for (var i = 0; i <= 500; i++) {
      controller.add(
        PulseCameraFrame(
          timestampMs: 50000 + (i * 33.333).round(),
          red: _syntheticPpgValue(timeSec: i / 30.0, bpm: 72.0),
          green: 42.0,
          blue: 38.0,
          fingerDetected: true,
        ),
      );
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(fakeCamera.stopped, isTrue);
    expect(find.text('Measurement complete'), findsOneWidget);

    // Tap Save to today button
    final saveBtn = find.textContaining('BPM to today');
    expect(saveBtn, findsOneWidget);
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    final repo = JournalRepository(db);
    final records = await repo.getAllRecords();
    expect(records, hasLength(1));
    expect(records.single.pulseBpm, isNotNull);
    expect((records.single.pulseBpm! - 72).abs(), lessThanOrEqualTo(2));

    await controller.close();
    await db.close();
  });

  group('BleHeartRatePacketDecoder (Bluetooth SIG 0x2A37)', () {
    test('decodes 8-bit and 16-bit heart rate packets with contact flags', () {
      // 8-bit BPM = 68, sensor contact detected (bits 1-2 = 11 -> 0x06)
      final p8 = BleHeartRatePacketDecoder.decode([0x06, 68]);
      expect(p8, isNotNull);
      expect(p8!.bpm, 68);
      expect(p8.sensorContact, isTrue);

      // 8-bit BPM = 75, sensor contact NOT detected (bits 1-2 = 10 -> 0x04)
      final pNoContact = BleHeartRatePacketDecoder.decode([0x04, 75]);
      expect(pNoContact?.bpm, 75);
      expect(pNoContact?.sensorContact, isFalse);

      // 16-bit BPM = 165 (0x00A5 little-endian -> [0xA5, 0x00]), flag bit 0 = 1
      final p16 = BleHeartRatePacketDecoder.decode([0x01, 0xA5, 0x00]);
      expect(p16?.bpm, 165);
      expect(p16?.sensorContact, isNull);

      // Rejects out-of-range / truncated payloads safely
      expect(BleHeartRatePacketDecoder.decode([0x00]), isNull);
      expect(BleHeartRatePacketDecoder.decode([0x00, 10]), isNull);
    });
  });

  testWidgets(
      'PulseScreen connects to BLE HR watch (Huawei 0x180D), streams live BPM, and saves to SQLite',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({'daylog_setup_completed': true});
    final sp = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    final camCtrl = StreamController<PulseCameraFrame>.broadcast(sync: true);
    final bleCtrl = StreamController<BleHrEvent>.broadcast(sync: true);
    final fakeBle = _FakeBleHeartRateService(controller: bleCtrl);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp(
          home: PulseScreen(
            cameraService: _FakePulseCameraService(controller: camCtrl),
            bleService: fakeBle,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Switch to Bluetooth HR mode
    await tester.tap(find.text('Bluetooth HR'));
    await tester.pumpAndSettle();

    // Start BLE scan and emit a Huawei Watch broadcasting 0x180D
    await tester.tap(find.text('Scan for HR devices'));
    await tester.pump();
    expect(fakeBle.scanStarted, isTrue);

    bleCtrl.add(
      const BleHrDevicesEvent(
        isScanning: true,
        devices: [
          BleHrDevice(
            address: 'AA:BB:CC:DD:EE:FF',
            name: 'HUAWEI WATCH GT',
            rssi: -48,
            advertisesHrService: true,
            isBonded: true,
          ),
        ],
      ),
    );
    await tester.pump();
    expect(find.text('HUAWEI WATCH GT'), findsOneWidget);

    // Connect to the watch and emit live BPM packets (64, 68, 72 -> Avg 68)
    await tester.tap(find.text('Connect'));
    await tester.pump();
    expect(fakeBle.connectedAddress, 'AA:BB:CC:DD:EE:FF');

    bleCtrl.add(
      const BleHrConnectionEvent(
        state: 'connected',
        deviceName: 'HUAWEI WATCH GT',
        deviceAddress: 'AA:BB:CC:DD:EE:FF',
      ),
    );
    bleCtrl.add(
      const BleHrMeasurementEvent(
        bpm: 64,
        timestampMs: 1000,
        sensorContact: true,
      ),
    );
    bleCtrl.add(
      const BleHrMeasurementEvent(
        bpm: 68,
        timestampMs: 2000,
        sensorContact: true,
      ),
    );
    bleCtrl.add(
      const BleHrMeasurementEvent(
        bpm: 72,
        timestampMs: 3000,
        sensorContact: true,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Live from HUAWEI WATCH GT'), findsOneWidget);
    expect(find.text('Save 68 BPM to today'), findsOneWidget);

    await tester.ensureVisible(find.text('Save 68 BPM to today'));
    await tester.tap(find.text('Save 68 BPM to today'));
    await tester.pumpAndSettle();

    final repo = JournalRepository(db);
    final records = await repo.getAllRecords();
    expect(records, hasLength(1));
    expect(records.single.pulseBpm, 68);

    await camCtrl.close();
    await bleCtrl.close();
    await db.close();
  });

  testWidgets(
      'JournalScreen allows entering Steps, Heart Rate, and Screen Time and saves them to SQLite',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({'daylog_setup_completed': true});
    final sp = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const MaterialApp(
          home: JournalScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Scroll to Steps, Heart Rate, and Screen Time rows inside Journal
    final dialogFields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );

    final stepsRow = find.text('Tap to enter steps manually');
    await tester.ensureVisible(stepsRow);
    await tester.pumpAndSettle();
    await tester.tap(stepsRow);
    await tester.pumpAndSettle();
    await tester.enterText(dialogFields.first, '8420');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      find.text('${UnitConverter.formatStepsCount(8420)} steps'),
      findsOneWidget,
    );

    // 2. Enter Heart Rate
    final pulseRow =
        find.text('Tap to enter BPM or measure via Camera / Watch');
    await tester.ensureVisible(pulseRow);
    await tester.pumpAndSettle();
    await tester.tap(pulseRow);
    await tester.pumpAndSettle();
    await tester.enterText(dialogFields.first, '65');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Heart rate: 65 BPM'), findsOneWidget);

    // 3. Enter Screen Time (2h 35m = 155 min)
    final stRow = find.text('Tap to enter screen time manually');
    await tester.ensureVisible(stRow);
    await tester.pumpAndSettle();
    await tester.tap(stRow);
    await tester.pumpAndSettle();
    await tester.enterText(dialogFields.at(0), '2');
    await tester.enterText(dialogFields.at(1), '35');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Screen Time: 2h 35m'), findsOneWidget);

    // Save entry and verify SQLite persistence
    await tester.tap(find.text('Save entry'));
    await tester.pumpAndSettle();

    final repo = JournalRepository(db);
    final records = await repo.getAllRecords();
    expect(records, hasLength(1));
    expect(records.single.steps, 8420);
    expect(records.single.pulseBpm, 65);
    expect(records.single.screenTimeMinutes, 155);

    await db.close();
  });
}
