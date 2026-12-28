import 'package:daylog/app/daylog_app.dart';
import 'package:daylog/core/database/app_database.dart';
import 'package:daylog/core/database/database_provider.dart';
import 'package:daylog/core/utils/date_utils.dart';
import 'package:daylog/features/journal/data/journal_repository.dart';
import 'package:daylog/features/settings/data/preferences_repository.dart';
import 'package:daylog/shared/models/food_item.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
  });

  testWidgets(
      'Activity Ideas updates immediately after logging food directly on Ideas screen',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'daylog_setup_completed': true});
    final sp = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const DaylogApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to More -> Activity ideas
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Activity ideas'));
    await tester.pumpAndSettle();

    // Initially no food logged today
    expect(find.text('No food or snacks logged today'), findsOneWidget);

    // Log a food item straight from Activity Ideas
    await tester.ensureVisible(find.text('Log food or snack'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log food or snack'));
    await tester.pumpAndSettle();

    // Pick first seeded item ("Apple" or any seeded food) and tap "Add to day"
    await tester.tap(find.text('Apple').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to day'));
    await tester.pumpAndSettle();

    // Suggestions should appear immediately without reloading or switching tabs
    expect(find.text('No food or snacks logged today'), findsNothing);
    expect(find.text('Movement options'), findsOneWidget);
    expect(find.textContaining('left to offset'), findsOneWidget);

    // Dispose cleanly before closing in-memory Drift DB
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => db.close());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets(
      'logging food in Journal persists immediately and shows up in Activity Ideas without tapping Save entry',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'daylog_setup_completed': true});
    final sp = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const DaylogApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Open Journal via center "+" tab
    await tester.tap(find.text('Add to journal'));
    await tester.pumpAndSettle();

    // Switch to Food focus tab for quick access and add an item
    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Banana').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to day'));
    await tester.pumpAndSettle();

    // Do NOT tap "Save entry" — switch straight to More -> Activity ideas
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Activity ideas'));
    await tester.pumpAndSettle();

    // Activity ideas must immediately reflect the food logged in Journal
    expect(find.text('No food or snacks logged today'), findsNothing);
    expect(find.text('Movement options'), findsOneWidget);
    expect(find.textContaining('left to offset'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => db.close());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets(
      'Activity Ideas recovers from stale previous-day currentDateKeyProvider after midnight rollover',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'daylog_setup_completed': true});
    final sp = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    final repo = JournalRepository(db);
    final todayKey = DaylogDateUtils.toDateKey(DaylogDateUtils.today());
    final yesterdayKey = DaylogDateUtils.toDateKey(
      DaylogDateUtils.today().subtract(const Duration(days: 1)),
    );

    // Pre-populate a food log for TODAY while simulating a stale yesterday date key
    await repo.addFoodLog(
      todayKey,
      const FoodLogItem(
        foodName: 'Oatmeal',
        servingLabel: '1 bowl',
        servings: 1.0,
        caloriesPerServing: 320,
        totalCalories: 320,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          appDatabaseProvider.overrideWithValue(db),
          currentDateKeyProvider.overrideWith((ref) => yesterdayKey),
        ],
        child: const DaylogApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Activity ideas'));
    await tester.pumpAndSettle();

    // Stale date key must auto-sync to today so today's Oatmeal (320 kcal) shows suggestions
    expect(find.text('Movement options'), findsOneWidget);
    expect(find.textContaining('320 kcal'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => db.close());
    await tester.pump(const Duration(milliseconds: 50));
  });
}
