import 'package:daylog/core/database/app_database.dart';
import 'package:daylog/core/l10n/app_localizations.dart';
import 'package:daylog/features/journal/data/journal_repository.dart';
import 'package:daylog/features/widget/data/home_widget_service.dart';
import 'package:daylog/shared/models/daily_record.dart';
import 'package:daylog/shared/models/user_preferences.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Quick Settings Tiles hydration & snapshot support', () {
    test('addHydration supports negative delta from Less Water tile cleanly',
        () async {
      final db = AppDatabase(NativeDatabase.memory());
      final repo = JournalRepository(db);

      await repo.addHydration('2026-12-22', 500);
      expect(
        (await repo.getRecordByDateKey('2026-12-22'))?.hydrationMl,
        500,
      );

      // Subtract 250 ml via Less Water Quick Settings Tile
      await repo.addHydration('2026-12-22', -250);
      expect(
        (await repo.getRecordByDateKey('2026-12-22'))?.hydrationMl,
        250,
      );

      // Subtracting beyond 0 clamps cleanly and clears hydration
      await repo.addHydration('2026-12-22', -500);
      expect(
        (await repo.getRecordByDateKey('2026-12-22'))?.hydrationMl,
        isNull,
      );

      // Subtracting on an unlogged day never fabricates an entry
      await repo.addHydration('2026-12-21', -250);
      expect(await repo.getRecordByDateKey('2026-12-21'), isNull);

      await db.close();
    });

    test('HomeWidgetSnapshot serializes sleepText and stepsText for QS tiles',
        () async {
      await initializeDateFormatting('en');
      final now = DateTime(2026, 12, 22);
      final record = DailyRecord(
        dateKey: '2026-12-22',
        sleepMinutes: 465,
        steps: 6420,
        hydrationMl: 1250,
        createdAt: now,
        updatedAt: now,
      );
      final snap = HomeWidgetSnapshot.fromData(
        todayRecord: record,
        activeHabitsCount: 3,
        prefs: const UserPreferences(),
        l10n: const AppLocalizations(Locale('en')),
        isLockEnabled: false,
        now: now,
      );

      final map = snap.toMap();
      expect(map['sleepText'], '7h 45m');
      expect(map['stepsText'], '6\u2009420');
    });

    test('HomeWidgetService forwards negative pending water and QS tile pin',
        () async {
      const channel = MethodChannel(HomeWidgetService.channelName);
      String? requestedTile;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'consumePendingWater') {
          return {'dateKey': '2026-12-22', 'deltaMl': -250};
        }
        if (call.method == 'requestAddQuickTile') {
          requestedTile = call.arguments as String?;
          return true;
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final service = HomeWidgetService();
      final pending = await service.consumePendingWater();
      expect(pending, isNotNull);
      expect(pending!.dateKey, '2026-12-22');
      expect(pending.deltaMl, -250);

      final ok = await service.requestAddQuickTile(
        DaylogQuickTileType.lessWater,
      );
      expect(ok, isTrue);
      expect(requestedTile, 'less_water');
    });
  });
}
