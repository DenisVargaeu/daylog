import 'package:daylog/core/database/app_database.dart';
import 'package:daylog/core/database/database_provider.dart';
import 'package:daylog/core/l10n/app_localizations.dart';
import 'package:daylog/core/utils/date_utils.dart';
import 'package:daylog/features/journal/data/journal_repository.dart';
import 'package:daylog/features/screen_time/data/screen_time_service.dart';
import 'package:daylog/features/screen_time/presentation/screen_time_screen.dart';
import 'package:daylog/features/settings/data/backup_service.dart';
import 'package:daylog/features/settings/data/preferences_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Screen time database & backup integration', () {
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

    test('syncDailyScreenTime stores daily minutes and skips zero days',
        () async {
      final updated1 = await repo.syncDailyScreenTime({
        '2026-12-20': 145,
        '2026-12-21': 210,
        '2026-12-22': 0,
      });
      expect(updated1, 2);

      expect(
        (await repo.getRecordByDateKey('2026-12-20'))?.screenTimeMinutes,
        145,
      );
      expect(
        (await repo.getRecordByDateKey('2026-12-21'))?.screenTimeMinutes,
        210,
      );
      expect(await repo.getRecordByDateKey('2026-12-22'), isNull);

      final updated2 = await repo.syncDailyScreenTime({
        '2026-12-20': 90, // lower value does not overwrite
        '2026-12-21': 240, // higher value updates
      });
      expect(updated2, 1);

      expect(
        (await repo.getRecordByDateKey('2026-12-20'))?.screenTimeMinutes,
        145,
      );
      expect(
        (await repo.getRecordByDateKey('2026-12-21'))?.screenTimeMinutes,
        240,
      );
    });

    test('JSON v6 export and import round-trip screenTimeMinutes cleanly',
        () async {
      await repo.syncDailyScreenTime({'2026-12-22': 195});
      final json = await backup.buildJsonExport();
      final parsed = backup.parseJsonExport(json);

      expect(parsed.schemaVersion, BackupService.currentExportVersion);
      expect(parsed.records.single.screenTimeMinutes, 195);

      await backup.applyJsonImport(parsed, replaceExisting: true);
      final restored = await repo.getRecordByDateKey('2026-12-22');
      expect(restored?.screenTimeMinutes, 195);
    });
  });

  group('ScreenTimeChannel payload parsing', () {
    test('parseStatusMap parses usage stats, night usage, wakeups and top apps',
        () {
      final parsed = ScreenTimeChannel.parseStatusMap({
        'hasPermission': true,
        'enabled': true,
        'todayKey': '2026-12-22',
        'todayMinutes': 155,
        'lateNightMinutes': 22,
        'screenWakeups': 34,
        'dailyMinutes': {
          '2026-12-21': 180,
          '2026-12-22': 155,
          '2026-12-20': 0,
        },
        'topApps': [
          {
            'packageName': 'com.google.android.youtube',
            'appName': 'YouTube',
            'minutes': 62,
          },
          {
            'packageName': 'com.android.chrome',
            'appName': 'Chrome',
            'minutes': 31,
          },
        ],
      });

      expect(parsed, isNotNull);
      expect(parsed!.isActivelyTracking, isTrue);
      expect(parsed.todayMinutes, 155);
      expect(parsed.lateNightMinutes, 22);
      expect(parsed.screenWakeups, 34);
      expect(parsed.dailyMinutes['2026-12-21'], 180);
      expect(parsed.dailyMinutes.containsKey('2026-12-20'), isFalse);
      expect(parsed.topApps.length, 2);
      expect(parsed.topApps.first.appName, 'YouTube');
      expect(parsed.topApps.first.minutes, 62);
    });
  });

  testWidgets('ScreenTimeScreen renders offline info, today total and top apps',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());

    final todayKey = DaylogDateUtils.toDateKey(DaylogDateUtils.today());
    const channel = MethodChannel(ScreenTimeChannel.channelName);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (MethodCall call) async {
        if (call.method == 'getStatus') {
          return {
            'hasPermission': true,
            'enabled': true,
            'todayKey': todayKey,
            'todayMinutes': 135,
            'lateNightMinutes': 18,
            'screenWakeups': 27,
            'dailyMinutes': {todayKey: 135},
            'topApps': [
              {
                'packageName': 'com.google.android.youtube',
                'appName': 'YouTube',
                'minutes': 54,
              },
            ],
          };
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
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
          home: ScreenTimeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('100% offline phone usage stats'), findsOneWidget);
    expect(find.text('2h 15m'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(find.text('YouTube'), 250);
    await tester.pumpAndSettle();
    expect(find.text('YouTube'), findsOneWidget);

    await db.close();
  });
}
