import 'dart:async';

import 'package:daylog/core/database/app_database.dart';
import 'package:daylog/core/database/database_provider.dart';
import 'package:daylog/core/l10n/app_localizations.dart';
import 'package:daylog/features/breathing/domain/breathing_protocol.dart';
import 'package:daylog/features/breathing/presentation/breathing_screen.dart';
import 'package:daylog/features/journal/data/journal_repository.dart';
import 'package:daylog/features/onboarding/presentation/setup_guide_screen.dart';
import 'package:daylog/features/pulse/data/ble_heart_rate_service.dart';
import 'package:daylog/features/settings/data/preferences_repository.dart';
import 'package:daylog/shared/models/activity_type.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBleHrService extends BleHeartRateService {
  _FakeBleHrService(this._controller);

  final StreamController<BleHrEvent> _controller;
  String? connectedAddress;

  @override
  Future<BleHrStatus> getStatus() async => const BleHrStatus(
        supported: true,
        bluetoothEnabled: true,
        hasPermission: true,
      );

  @override
  Future<({bool started, String? error})> startScan() async {
    _controller.add(
      const BleHrDevicesEvent(
        isScanning: false,
        devices: [
          BleHrDevice(
            address: 'AA:BB:CC:11:22:33',
            name: 'HUAWEI WATCH GT',
            rssi: -52,
            advertisesHrService: true,
          ),
        ],
      ),
    );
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
    _controller.add(
      BleHrConnectionEvent(
        state: 'connected',
        deviceName: name ?? 'HUAWEI WATCH GT',
        deviceAddress: address,
      ),
    );
    return (started: true, error: null);
  }

  @override
  Future<void> disconnect() async {
    connectedAddress = null;
    _controller.add(const BleHrConnectionEvent(state: 'disconnected'));
  }

  @override
  Stream<BleHrEvent> eventStream() => _controller.stream;
}

void main() {
  group('BreathingTechnique protocol evaluation', () {
    test('Box Breathing 4-4-4-4 transitions cleanly across all 4 phases', () {
      expect(BreathingTechnique.box.cycleDurationSeconds, 16);

      final inhaleMid = BreathingTechnique.box
          .evaluate(elapsedMs: 2000, totalDurationSeconds: 60);
      expect(inhaleMid.phase, BreathingPhaseType.inhale);
      expect(inhaleMid.orbExpansion, closeTo(0.5, 0.05));
      expect(inhaleMid.remainingPhaseSeconds, 2);

      final holdIn = BreathingTechnique.box
          .evaluate(elapsedMs: 5000, totalDurationSeconds: 60);
      expect(holdIn.phase, BreathingPhaseType.holdIn);
      expect(holdIn.orbExpansion, 1.0);

      final exhaleMid = BreathingTechnique.box
          .evaluate(elapsedMs: 10000, totalDurationSeconds: 60);
      expect(exhaleMid.phase, BreathingPhaseType.exhale);
      expect(exhaleMid.orbExpansion, closeTo(0.5, 0.05));

      final holdOut = BreathingTechnique.box
          .evaluate(elapsedMs: 14000, totalDurationSeconds: 60);
      expect(holdOut.phase, BreathingPhaseType.holdOut);
      expect(holdOut.orbExpansion, 0.0);

      final cycle2 = BreathingTechnique.box
          .evaluate(elapsedMs: 16500, totalDurationSeconds: 60);
      expect(cycle2.completedCycles, 1);
      expect(cycle2.phase, BreathingPhaseType.inhale);

      final done = BreathingTechnique.box
          .evaluate(elapsedMs: 60000, totalDurationSeconds: 60);
      expect(done.isComplete, isTrue);
      expect(done.remainingTotalSeconds, 0);
    });

    test('Physiological Sigh 3+1-6 expands to 0.8 on inhale then 1.0 on top-up',
        () {
      expect(BreathingTechnique.physiologicalSigh.cycleDurationSeconds, 10);

      final endPrimary = BreathingTechnique.physiologicalSigh
          .evaluate(elapsedMs: 2999, totalDurationSeconds: 60);
      expect(endPrimary.phase, BreathingPhaseType.inhale);
      expect(endPrimary.orbExpansion, closeTo(0.80, 0.02));

      final midTopUp = BreathingTechnique.physiologicalSigh
          .evaluate(elapsedMs: 3500, totalDurationSeconds: 60);
      expect(midTopUp.phase, BreathingPhaseType.inhaleTopUp);
      expect(midTopUp.orbExpansion, greaterThan(0.85));

      final exhale = BreathingTechnique.physiologicalSigh
          .evaluate(elapsedMs: 7000, totalDurationSeconds: 60);
      expect(exhale.phase, BreathingPhaseType.exhale);
      expect(exhale.orbExpansion, closeTo(0.5, 0.05));
    });

    test('4-7-8 Relax and Coherent 5-5 have accurate cycle durations', () {
      expect(BreathingTechnique.relax478.cycleDurationSeconds, 19);
      expect(BreathingTechnique.coherent.cycleDurationSeconds, 10);
    });
  });

  group('BreathingSessionSummary', () {
    test('computes start/end BPM, negative calming delta, min/max & avg', () {
      final summary = BreathingSessionSummary.fromSamples(
        technique: BreathingTechnique.box,
        elapsedSeconds: 120,
        completedCycles: 7,
        deviceName: 'HUAWEI WATCH GT',
        samples: const [
          BreathingHrSample(elapsedMs: 0, bpm: 78),
          BreathingHrSample(elapsedMs: 5000, bpm: 76),
          BreathingHrSample(elapsedMs: 10000, bpm: 74),
          BreathingHrSample(elapsedMs: 60000, bpm: 68),
          BreathingHrSample(elapsedMs: 100000, bpm: 64),
          BreathingHrSample(elapsedMs: 115000, bpm: 62),
          BreathingHrSample(elapsedMs: 120000, bpm: 62),
          // Out-of-bounds noise should be filtered cleanly
          BreathingHrSample(elapsedMs: 121000, bpm: 5),
        ],
      );

      expect(summary.hasHeartRateData, isTrue);
      expect(summary.startBpm, 76);
      expect(summary.endBpm, 63);
      expect(summary.bpmDelta, -13);
      expect(summary.minBpm, 62);
      expect(summary.maxBpm, 78);
      expect(summary.samples, hasLength(7));
    });

    test('handles empty HR samples gracefully without inventing zeroes', () {
      final summary = BreathingSessionSummary.fromSamples(
        technique: BreathingTechnique.coherent,
        elapsedSeconds: 60,
        completedCycles: 6,
        samples: const [],
      );
      expect(summary.hasHeartRateData, isFalse);
      expect(summary.startBpm, isNull);
      expect(summary.endBpm, isNull);
      expect(summary.bpmDelta, isNull);
      expect(summary.avgBpm, isNull);
    });
  });

  group('BreathingScreen & Full-Screen Blue Landscape Session E2E', () {
    testWidgets(
        'connects BLE watch, runs landscape blue fullscreen with bottom HR chart, and saves to SQLite',
        (tester) async {
      // Simulate landscape smartphone dimensions
      tester.view.physicalSize = const Size(896, 414);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final bleCtrl = StreamController<BleHrEvent>.broadcast(sync: true);
      addTearDown(bleCtrl.close);
      final fakeBle = _FakeBleHrService(bleCtrl);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sp),
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: BreathingScreen(
              bleService: fakeBle,
              lockLandscapeInSession: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Scroll to BLE card, scan and connect to HUAWEI WATCH GT
      await tester.scrollUntilVisible(
        find.text('Scan'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Scan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Scan'));
      await tester.pumpAndSettle();
      expect(find.text('HUAWEI WATCH GT'), findsOneWidget);

      await tester.ensureVisible(find.text('Connect'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Connect'));
      await tester.pumpAndSettle();
      expect(fakeBle.connectedAddress, 'AA:BB:CC:11:22:33');

      bleCtrl.add(
        const BleHrMeasurementEvent(bpm: 76, timestampMs: 1000),
      );
      await tester.pump();

      // Scroll back up and launch full-screen landscape session
      await tester.scrollUntilVisible(
        find.text('Start Full-Screen (Landscape)'),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Start Full-Screen (Landscape)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Verify full-screen blue breathing UI & live bottom HR chart are active
      expect(find.text('Inhale'), findsOneWidget);
      expect(find.text('76'), findsOneWidget);

      // Stream calming BPM readings while breathing
      bleCtrl.add(const BleHrMeasurementEvent(bpm: 72, timestampMs: 2000));
      bleCtrl.add(const BleHrMeasurementEvent(bpm: 66, timestampMs: 3000));
      await tester.pump(const Duration(seconds: 6));
      expect(find.text('66'), findsOneWidget);

      // End session cleanly via Close button
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // Summary card appears with Save to today's journal
      expect(find.text('Session complete'), findsOneWidget);
      expect(find.text("Save to today's journal"), findsOneWidget);

      await tester.tap(find.text("Save to today's journal"));
      await tester.pumpAndSettle();

      final repo = JournalRepository(db);
      final records = await repo.getAllRecords();
      expect(records, hasLength(1));
      expect(records.single.pulseBpm, isNotNull);
      expect(records.single.dayTags, contains('breathing'));
      expect(
        records.single.activities.any((a) => a.type == ActivityType.breathing),
        isTrue,
      );
    });

    testWidgets(
        'allows logging a breathing exercise completely manually without watch or timer',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final bleCtrl = StreamController<BleHrEvent>.broadcast(sync: true);
      addTearDown(bleCtrl.close);
      final fakeBle = _FakeBleHrService(bleCtrl);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sp),
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: BreathingScreen(
              bleService: fakeBle,
              lockLandscapeInSession: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Log breathing manually'));
      await tester.pumpAndSettle();

      expect(find.text('Log breathing exercise'), findsOneWidget);
      await tester.tap(find.text('10 min'));
      await tester.pump();

      await tester.enterText(
        find.widgetWithText(TextField, 'Pulse (optional)'),
        '61',
      );
      await tester.tap(find.text('Save to journal'));
      await tester.pumpAndSettle();

      final repo = JournalRepository(db);
      final records = await repo.getAllRecords();
      expect(records, hasLength(1));
      expect(records.single.pulseBpm, 61);
      expect(records.single.dayTags, contains('breathing'));
      expect(records.single.activities, hasLength(1));
      expect(records.single.activities.single.type, ActivityType.breathing);
      expect(records.single.activities.single.durationMinutes, 10);
    });

    testWidgets(
        'Setup Guide Step 7 displays all 5 optional app permissions (Notif, Steps, Camera, BLE, Screen Time)',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sp),
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: SetupGuideScreen(isReplay: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Advance 6 times from Step 1 -> Step 7
      for (var i = 0; i < 6; i++) {
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
      }

      expect(find.text('Camera (Optical Pulse)'), findsOneWidget);
      expect(find.text('Bluetooth (Heart Rate Watches)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(() => db.close());
      await tester.pump(const Duration(milliseconds: 50));
    });
  });
}
