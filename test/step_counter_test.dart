import 'package:daylog/core/database/app_database.dart';
import 'package:daylog/core/database/database_provider.dart';
import 'package:daylog/core/l10n/app_localizations.dart';
import 'package:daylog/core/utils/date_utils.dart';
import 'package:daylog/core/utils/unit_converter.dart';
import 'package:daylog/features/journal/data/journal_repository.dart';
import 'package:daylog/features/settings/data/backup_service.dart';
import 'package:daylog/features/settings/data/preferences_repository.dart';
import 'package:daylog/features/steps/data/step_counter_service.dart';
import 'package:daylog/features/steps/presentation/steps_screen.dart';
import 'package:daylog/shared/models/user_preferences.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Step counter database & backup integration', () {
    late AppDatabase db;
    late JournalRepository repo;
    late BackupService backup;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = JournalRepository(db);
      backup = BackupService(db, repo);
    });

    tearDown(() async {
      await db.close();
    });

    test(
        'syncDailySteps persists steps per day and keeps higher existing count',
        () async {
      final updated1 = await repo.syncDailySteps({
        '2026-12-20': 4200,
        '2026-12-21': 7850,
        '2026-12-22': 0, // zero days are never fabricated
      });
      expect(updated1, 2);

      final r20 = await repo.getRecordByDateKey('2026-12-20');
      final r21 = await repo.getRecordByDateKey('2026-12-21');
      final r22 = await repo.getRecordByDateKey('2026-12-22');
      expect(r20?.steps, 4200);
      expect(r21?.steps, 7850);
      expect(r22, isNull);

      // Lower count does not overwrite higher count; higher count updates.
      final updated2 = await repo.syncDailySteps({
        '2026-12-20': 1500,
        '2026-12-21': 9100,
      });
      expect(updated2, 1);

      expect((await repo.getRecordByDateKey('2026-12-20'))?.steps, 4200);
      expect((await repo.getRecordByDateKey('2026-12-21'))?.steps, 9100);
    });

    test('JSON export and import preserve daily steps cleanly', () async {
      await repo.syncDailySteps({'2026-12-22': 6543});
      final json = await backup.buildJsonExport();
      final parsed = backup.parseJsonExport(json);

      expect(parsed.schemaVersion, BackupService.currentExportVersion);
      expect(parsed.records.single.steps, 6543);

      await backup.applyJsonImport(parsed, replaceExisting: true);
      final restored = await repo.getRecordByDateKey('2026-12-22');
      expect(restored?.steps, 6543);
    });
  });

  group('Step formatting & native payload parsing', () {
    test('UnitConverter formats step counts and approximate distances', () {
      expect(UnitConverter.formatStepsCount(8420), '8\u2009420');
      expect(UnitConverter.formatStepsCount(500), '500');
      expect(
        UnitConverter.formatStepDistance(10000, HeightUnit.cm),
        '7.50 km',
      );
      expect(
        UnitConverter.formatStepDistance(10000, HeightUnit.ftIn),
        endsWith(' mi'),
      );
    });

    test('StepCounterChannel.parseStatusMap parses native status map', () {
      final parsed = StepCounterChannel.parseStatusMap({
        'sensorAvailable': true,
        'hasPermission': true,
        'enabled': true,
        'todayKey': '2026-12-22',
        'todaySteps': 5120,
        'dailySteps': {
          '2026-12-21': 8400,
          '2026-12-22': 5120,
          '2026-12-20': 0,
        },
      });
      expect(parsed, isNotNull);
      expect(parsed!.isActivelyTracking, isTrue);
      expect(parsed.todaySteps, 5120);
      expect(parsed.dailySteps['2026-12-21'], 8400);
      expect(parsed.dailySteps.containsKey('2026-12-20'), isFalse);
    });
  });

  testWidgets('StepsScreen renders phone-only warning and recorded steps',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    final repo = JournalRepository(db);

    final todayKey = DaylogDateUtils.toDateKey(DaylogDateUtils.today());
    await repo.syncDailySteps({todayKey: 4321});

    const stepChannel = MethodChannel(StepCounterChannel.channelName);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      stepChannel,
      (MethodCall call) async {
        if (call.method == 'getStatus' || call.method == 'syncNow') {
          return {
            'sensorAvailable': true,
            'hasPermission': true,
            'enabled': true,
            'todayKey': todayKey,
            'todaySteps': 4321,
            'dailySteps': {todayKey: 4321},
          };
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        stepChannel,
        null,
      );
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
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
          home: StepsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Phone-only step counting'), findsOneWidget);
    expect(
      find.textContaining('only while carrying your phone'),
      findsOneWidget,
    );
    expect(find.text('4\u2009321'), findsAtLeastNWidgets(1));

    await db.close();
  });
}
