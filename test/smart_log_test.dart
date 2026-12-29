import 'package:daylog/app/daylog_app.dart';
import 'package:daylog/core/database/app_database.dart' hide MedicationItem;
import 'package:daylog/core/database/database_provider.dart';
import 'package:daylog/core/utils/date_utils.dart';
import 'package:daylog/features/journal/data/journal_repository.dart';
import 'package:daylog/features/settings/data/preferences_repository.dart';
import 'package:daylog/features/smart_log/domain/smart_log_parser.dart';
import 'package:daylog/shared/models/activity_type.dart';
import 'package:daylog/shared/models/book_item.dart';
import 'package:daylog/shared/models/caffeine_and_tags.dart';
import 'package:daylog/shared/models/daily_record.dart';
import 'package:daylog/shared/models/food_item.dart';
import 'package:daylog/shared/models/medication_item.dart';
import 'package:daylog/shared/models/mood_level.dart';
import 'package:daylog/shared/models/sleep_quality.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
  });

  final sampleFoods = [
    FoodCatalogItem(
      id: 1,
      name: 'Apple',
      category: FoodCategory.fruit,
      servingLabel: '1 medium',
      caloriesPerServing: 95,
      isCustom: false,
      isArchived: false,
      createdAt: DateTime(2026, 1, 1),
    ),
    FoodCatalogItem(
      id: 2,
      name: 'Banana',
      category: FoodCategory.fruit,
      servingLabel: '1 medium',
      caloriesPerServing: 105,
      isCustom: false,
      isArchived: false,
      createdAt: DateTime(2026, 1, 1),
    ),
  ];

  final sampleBooks = [
    BookItem(
      id: 1,
      title: 'Atomic Habits',
      totalPages: 320,
      isArchived: false,
      createdAt: DateTime(2026, 1, 1),
    ),
  ];

  group('SmartLogParser (offline SK/EN/DE NLP)', () {
    test('parses a rich Slovak sentence without diacritics and with typos', () {
      final res = SmartLogParser.parse(
        'Dnes som spal 7,5h, vipil 2l vodi, 2 espressa o 9:00 a 14:30, '
        'behal som 35 min, zjedol 2 jablka, vaha 78,4 kg, 10500 krokov, '
        'precital som po stranu 120, mam skvelu naladu ale boli ma hlava',
        foodCatalog: sampleFoods,
        activeBooks: sampleBooks,
        now: DateTime(2026, 12, 29, 12, 0),
      );

      expect(res.sleepMinutes, 450);
      expect(res.hydrationDeltaMl, 2000);
      expect(res.caffeineLogs.length, 2);
      expect(res.caffeineLogs[0].drinkType, CaffeineDrinkType.espresso);
      expect(res.caffeineLogs[0].timeOfDay, '09:00');
      expect(res.caffeineLogs[1].timeOfDay, '14:30');
      expect(res.activities.length, 1);
      expect(res.activities.first.type, ActivityType.run);
      expect(res.activities.first.durationMinutes, 35);
      expect(res.foodLogs.length, 1);
      expect(res.foodLogs.first.foodName, 'Apple');
      expect(res.foodLogs.first.servings, 2.0);
      expect(res.weightKg, 78.4);
      expect(res.steps, 10500);
      expect(res.readingLogs.length, 1);
      expect(res.readingLogs.first.pageNumber, 120);
      expect(res.mood, MoodLevel.great);
      expect(res.dayTags, contains('headache'));
    });

    test('parses English and German sentences cleanly', () {
      final en = SmartLogParser.parse(
        'Slept 8h 15m well, drank 3 glasses of water, matcha at 15:00, '
        'cycled 45 min, ate a banana, feeling good, focused and outdoors',
        foodCatalog: sampleFoods,
        now: DateTime(2026, 12, 29, 15, 0),
      );
      expect(en.sleepMinutes, 495);
      expect(en.sleepQuality, SleepQuality.good);
      expect(en.hydrationDeltaMl, 750);
      expect(en.caffeineLogs.single.drinkType, CaffeineDrinkType.matcha);
      expect(en.caffeineLogs.single.timeOfDay, '15:00');
      expect(en.activities.single.type, ActivityType.cycle);
      expect(en.activities.single.durationMinutes, 45);
      expect(en.foodLogs.single.foodName, 'Banana');
      expect(en.mood, MoodLevel.good);
      expect(en.dayTags, containsAll(['focused', 'outdoors']));

      final de = SmartLogParser.parse(
        '7,5h schlecht geschlafen, 1,5L Wasser getrunken, Kaffee um 8:30, '
        'Kopfschmerzen und gestresst',
        now: DateTime(2026, 12, 29, 10, 0),
      );
      expect(de.sleepMinutes, 450);
      expect(de.sleepQuality, SleepQuality.restless);
      expect(de.hydrationDeltaMl, 1500);
      expect(de.caffeineLogs.single.drinkType, CaffeineDrinkType.coffee);
      expect(de.caffeineLogs.single.timeOfDay, '08:30');
      expect(de.dayTags, containsAll(['headache', 'stressed']));
    });

    test('handles generic water mention and negated positive mood safely', () {
      final res = SmartLogParser.parse(
        'dnes som vypil vodu, nemam dobru naladu',
        now: DateTime(2026, 12, 29, 10, 0),
      );
      expect(res.hydrationDeltaMl, 250);
      expect(res.mood, MoodLevel.low);
    });

    test(
        'parses heart rate (BPM), screen time, active habits, and medications in SK/EN/DE',
        () {
      final sampleHabits = [
        HabitDefinition(
          id: 1,
          name: 'Morning stretch',
          iconKey: 'stretch',
          sortOrder: 0,
          isArchived: false,
          createdAt: DateTime(2026, 1, 1),
        ),
        HabitDefinition(
          id: 2,
          name: 'Mindful pause',
          iconKey: 'mindful',
          sortOrder: 1,
          isArchived: false,
          createdAt: DateTime(2026, 1, 1),
        ),
      ];
      final sampleMeds = [
        MedicationItem(
          id: 10,
          name: 'Vitamin D',
          dosage: '2000 IU',
          scheduleTimes: const ['08:00', '20:00'],
          daysOfWeek: MedicationItem.allWeekdays,
          reminderEnabled: true,
          reminderMinutesBefore: 20,
          isTemporary: false,
          isArchived: false,
          createdAt: DateTime(2026, 1, 1),
        ),
        MedicationItem(
          id: 11,
          name: 'Magnezium',
          dosage: '400 mg',
          scheduleTimes: const ['21:00'],
          daysOfWeek: MedicationItem.allWeekdays,
          reminderEnabled: false,
          reminderMinutesBefore: 20,
          isTemporary: false,
          isArchived: false,
          createdAt: DateTime(2026, 1, 1),
        ),
      ];

      final sk = SmartLogParser.parse(
        'tep 66 bpm, na mobile 2h 40m, dal som si rozcvicku a meditaciu, '
        'zobral som Vitamin D, nezobral som Magnezium',
        activeHabits: sampleHabits,
        activeMedications: sampleMeds,
        alreadyTakenMedSlots: const {'10@08:00'},
        now: DateTime(2026, 12, 29, 19, 30),
      );
      expect(sk.pulseBpm, 66);
      expect(sk.screenTimeMinutes, 160);
      expect(sk.completedHabits.map((h) => h.id), containsAll([1, 2]));
      expect(sk.medicationLogs, hasLength(1));
      expect(sk.medicationLogs.single.medicationId, 10);
      expect(sk.medicationLogs.single.scheduledTime, '20:00');

      final en = SmartLogParser.parse(
        'heart rate 71, screen time 3.5h, morning stretch',
        activeHabits: sampleHabits,
        now: DateTime(2026, 12, 29, 20, 0),
      );
      expect(en.pulseBpm, 71);
      expect(en.screenTimeMinutes, 210);
      expect(en.completedHabits.map((h) => h.id), [1]);

      final de = SmartLogParser.parse(
        'Puls 62, Bildschirmzeit 90 min, Vitamin D genommen',
        activeMedications: sampleMeds,
        now: DateTime(2026, 12, 29, 9, 0),
      );
      expect(de.pulseBpm, 62);
      expect(de.screenTimeMinutes, 90);
      expect(de.medicationLogs.single.medicationId, 10);
      expect(de.medicationLogs.single.scheduledTime, '08:00');
    });
  });

  testWidgets(
      'Smart Log opens from Home, previews items, excludes one, saves to SQLite, and respects optional toggle',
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

    // Smart Log bar is visible on Home by default
    final smartBar =
        find.text('Write what you did today… (water, sleep, coffee)');
    expect(smartBar, findsOneWidget);
    await tester.tap(smartBar);
    await tester.pumpAndSettle();

    // Tap first 1-tap example chip
    await tester.tap(
      find.text('Slept 7.5h, drank 2L water, espresso at 9:00, good mood'),
    );
    await tester.pumpAndSettle();

    // Should detect 4 items: sleep, hydration, espresso, mood
    expect(find.text('Detected (4)'), findsOneWidget);

    // Exclude "Mood: Good" before applying
    await tester.tap(find.widgetWithText(FilterChip, 'Mood: Good'));
    await tester.pumpAndSettle();
    expect(find.text('Detected (3)'), findsOneWidget);

    // Save the 3 selected items
    await tester.tap(find.text('Log 3 items'));
    await tester.pumpAndSettle();

    // Verify persisted cleanly in SQLite (with mood excluded)
    final todayKey = DaylogDateUtils.toDateKey(DaylogDateUtils.today());
    final saved = await JournalRepository(db).getRecordByDateKey(todayKey);
    expect(saved, isNotNull);
    expect(saved!.sleepMinutes, 450);
    expect(saved.hydrationMl, 2000);
    expect(saved.caffeineLogs.length, 1);
    expect(saved.caffeineLogs.first.timeOfDay, '09:00');
    expect(saved.mood, isNull);

    // Verify disabling smartLogEnabled hides the Home bar cleanly
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DaylogApp)),
    );
    await container
        .read(userPreferencesProvider.notifier)
        .setSmartLogEnabled(false);
    await tester.pumpAndSettle();
    expect(smartBar, findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => db.close());
    await tester.pump(const Duration(milliseconds: 50));
  });
}
