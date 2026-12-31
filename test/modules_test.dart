import 'dart:io';

import 'package:daylog/core/database/app_database.dart';
import 'package:daylog/core/database/database_provider.dart';
import 'package:daylog/core/l10n/app_localizations.dart';
import 'package:daylog/features/journal/data/journal_repository.dart';
import 'package:daylog/features/modules/data/module_repository.dart';
import 'package:daylog/features/modules/domain/daylog_module.dart';
import 'package:daylog/features/modules/presentation/modules_screen.dart';
import 'package:daylog/features/settings/data/backup_service.dart';
import 'package:daylog/features/settings/data/preferences_repository.dart';
import 'package:daylog/features/smart_log/domain/smart_log_parser.dart';
import 'package:daylog/shared/models/caffeine_and_tags.dart';
import 'package:daylog/shared/models/food_item.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sampleDlmodJson = '''
{
  "format": "daylog.module",
  "schemaVersion": 1,
  "id": "daylog.sample-pack",
  "name": {
    "en": "Slovak & Winter Pack",
    "sk": "Slovenský a zimný balíček",
    "de": "Slowakisches & Winter-Paket"
  },
  "version": "1.0.0",
  "author": "Denis Varga",
  "description": {
    "en": "Sample test pack covering all 5 module categories.",
    "sk": "Testovací balíček pokrývajúci všetkých 5 kategórií.",
    "de": "Testpaket mit allen 5 Modulkategorien."
  },
  "tags": ["official", "test"],
  "foods": [
    {
      "name": {
        "en": "Bryndzove halusky",
        "sk": "Bryndzové halušky",
        "de": "Brimsennockerl"
      },
      "category": "meal",
      "servingLabel": {
        "en": "1 plate (350 g)",
        "sk": "1 tanier (350 g)",
        "de": "1 Teller (350 g)"
      },
      "caloriesPerServing": 620,
      "aliases": ["halusky", "sheep dumplings"]
    }
  ],
  "sports": [
    {
      "name": {
        "en": "Alpine Skiing",
        "sk": "Zjazdové lyžovanie",
        "de": "Ski Alpin"
      },
      "icon": "ski",
      "approxKcalPerMinute": 8.0,
      "aliases": ["lyzovanie", "lyzoval", "skiing"]
    }
  ],
  "habits": [
    {
      "name": {
        "en": "Cold shower",
        "sk": "Studená sprcha",
        "de": "Kalte Dusche"
      },
      "icon": "water"
    }
  ],
  "caffeineDrinks": [
    {
      "name": {
        "en": "Flat White",
        "sk": "Flat White káva",
        "de": "Flat White Kaffee"
      },
      "caffeineMg": 130,
      "icon": "coffee",
      "aliases": ["flat white", "flatwhite"]
    }
  ],
  "dayTags": [
    {
      "name": {
        "en": "Sauna",
        "sk": "Sauna",
        "de": "Sauna"
      },
      "category": "body",
      "icon": "spa",
      "aliases": ["saunoval"]
    }
  ]
}
''';

void main() {
  group('DaylogModuleParser (strict EN / SK / DE)', () {
    test('parses valid trilingual .dlmod with all 5 categories and round-trips',
        () {
      final pkg = DaylogModuleParser.parseJsonString(_sampleDlmodJson);

      expect(pkg.id, 'daylog.sample-pack');
      expect(pkg.localizedName('en'), 'Slovak & Winter Pack');
      expect(pkg.localizedName('sk'), 'Slovenský a zimný balíček');
      expect(pkg.localizedName('de'), 'Slowakisches & Winter-Paket');
      expect(pkg.totalItemCount, 5);
      expect(pkg.foods.single.localizedName('sk'), 'Bryndzové halušky');
      expect(pkg.foods.single.localizedServingLabel('de'), '1 Teller (350 g)');
      expect(pkg.foods.single.category, FoodCategory.meal);
      expect(pkg.sports.single.localizedName('sk'), 'Zjazdové lyžovanie');
      expect(pkg.sports.single.localizedName('de'), 'Ski Alpin');
      expect(pkg.habits.single.localizedName('sk'), 'Studená sprcha');
      expect(pkg.caffeineDrinks.single.caffeineMg, 130);
      expect(pkg.dayTags.single.localizedName('en'), 'Sauna');
      expect(pkg.dayTags.single.category, DayTagCategory.body);

      final reparsed = DaylogModuleParser.parseJsonString(pkg.toPrettyJson());
      expect(reparsed.id, pkg.id);
      expect(reparsed.localizedName('sk'), pkg.localizedName('sk'));
      expect(reparsed.totalItemCount, pkg.totalItemCount);
    });

    test('rejects plain strings or missing en / sk / de translations', () {
      // Plain string module name instead of {en, sk, de}
      expect(
        () => DaylogModuleParser.parseJsonString(
          '{"format":"daylog.module","schemaVersion":1,"id":"bad.plain","name":"Plain","habits":[{"name":{"en":"A","sk":"B","de":"C"}}]}',
        ),
        throwsA(isA<DaylogModuleFormatException>()),
      );
      // Missing German translation on module name
      expect(
        () => DaylogModuleParser.parseJsonString(
          '{"format":"daylog.module","schemaVersion":1,"id":"bad.missing-de","name":{"en":"A","sk":"B"},"habits":[{"name":{"en":"A","sk":"B","de":"C"}}]}',
        ),
        throwsA(isA<DaylogModuleFormatException>()),
      );
      // Missing Slovak translation on a sport item
      expect(
        () => DaylogModuleParser.parseJsonString(
          '{"format":"daylog.module","schemaVersion":1,"id":"bad.sport-sk","name":{"en":"A","sk":"B","de":"C"},"sports":[{"name":{"en":"Ski","de":"Ski"},"approxKcalPerMinute":7.5}]}',
        ),
        throwsA(isA<DaylogModuleFormatException>()),
      );
      // Missing English translation on food servingLabel
      expect(
        () => DaylogModuleParser.parseJsonString(
          '{"format":"daylog.module","schemaVersion":1,"id":"bad.serving","name":{"en":"A","sk":"B","de":"C"},"foods":[{"name":{"en":"Soup","sk":"Polievka","de":"Suppe"},"servingLabel":{"sk":"1 miska","de":"1 Schüssel"},"caloriesPerServing":200}]}',
        ),
        throwsA(isA<DaylogModuleFormatException>()),
      );
      // Missing translation on habit, caffeine drink, and tag
      expect(
        () => DaylogModuleParser.parseJsonString(
          '{"format":"daylog.module","schemaVersion":1,"id":"bad.habit","name":{"en":"A","sk":"B","de":"C"},"habits":[{"name":{"en":"Read","sk":"Citat","de":""}}]}',
        ),
        throwsA(isA<DaylogModuleFormatException>()),
      );
      expect(
        () => DaylogModuleParser.parseJsonString(
          '{"format":"daylog.module","schemaVersion":1,"id":"bad.caff","name":{"en":"A","sk":"B","de":"C"},"caffeineDrinks":[{"name":{"en":"Tea","sk":"Caj"},"caffeineMg":40}]}',
        ),
        throwsA(isA<DaylogModuleFormatException>()),
      );
      expect(
        () => DaylogModuleParser.parseJsonString(
          '{"format":"daylog.module","schemaVersion":1,"id":"bad.tag","name":{"en":"A","sk":"B","de":"C"},"dayTags":[{"name":{"en":"Sauna","de":"Sauna"}}]}',
        ),
        throwsA(isA<DaylogModuleFormatException>()),
      );
    });

    test('validates all official .dlmod files in docs/modules/ have EN/SK/DE',
        () {
      final dir = Directory('docs/modules');
      expect(dir.existsSync(), isTrue);
      final files = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.dlmod'))
          .toList();
      expect(files.length, greaterThanOrEqualTo(5));
      for (final file in files) {
        final pkg = DaylogModuleParser.parseJsonString(file.readAsStringSync());
        expect(pkg.totalItemCount, greaterThan(0), reason: file.path);
        expect(pkg.name.en, isNotEmpty, reason: file.path);
        expect(pkg.name.sk, isNotEmpty, reason: file.path);
        expect(pkg.name.de, isNotEmpty, reason: file.path);
      }
    });

    test(
        'rejects oversized (>2 MB), bad format/version, invalid IDs, bad bounds & empty packs',
        () {
      // > 2 MB DoS guard
      final oversized =
          '{"format":"daylog.module","pad":"${'x' * (DaylogModulePackage.maxFileBytes + 64)}"}';
      expect(
        () => DaylogModuleParser.parseJsonString(oversized),
        throwsA(isA<DaylogModuleFormatException>()),
      );

      const invalidModules = <String>[
        'not json',
        '[]',
        '{"format":"other","schemaVersion":1,"id":"a.b","name":{"en":"A","sk":"A","de":"A"},"habits":[{"name":{"en":"H","sk":"H","de":"H"}}]}',
        '{"format":"daylog.module","schemaVersion":0,"id":"a.b","name":{"en":"A","sk":"A","de":"A"},"habits":[{"name":{"en":"H","sk":"H","de":"H"}}]}',
        '{"format":"daylog.module","schemaVersion":99,"id":"a.b","name":{"en":"A","sk":"A","de":"A"},"habits":[{"name":{"en":"H","sk":"H","de":"H"}}]}',
        // Invalid IDs (single char, path traversal, spaces)
        '{"format":"daylog.module","schemaVersion":1,"id":"x","name":{"en":"A","sk":"A","de":"A"},"habits":[{"name":{"en":"H","sk":"H","de":"H"}}]}',
        '{"format":"daylog.module","schemaVersion":1,"id":"../evil","name":{"en":"A","sk":"A","de":"A"},"habits":[{"name":{"en":"H","sk":"H","de":"H"}}]}',
        '{"format":"daylog.module","schemaVersion":1,"id":"bad id","name":{"en":"A","sk":"A","de":"A"},"habits":[{"name":{"en":"H","sk":"H","de":"H"}}]}',
        // Empty module (zero items)
        '{"format":"daylog.module","schemaVersion":1,"id":"empty.pack","name":{"en":"Empty","sk":"Prazdny","de":"Leer"}}',
        // Invalid category type & out-of-range calories/kcalPerMin
        '{"format":"daylog.module","schemaVersion":1,"id":"bad.foods","name":{"en":"A","sk":"A","de":"A"},"foods":"nope"}',
        '{"format":"daylog.module","schemaVersion":1,"id":"bad.kcal","name":{"en":"A","sk":"A","de":"A"},"foods":[{"name":{"en":"X","sk":"X","de":"X"},"servingLabel":{"en":"1","sk":"1","de":"1"},"caloriesPerServing":99999}]}',
        '{"format":"daylog.module","schemaVersion":1,"id":"bad.sport","name":{"en":"A","sk":"A","de":"A"},"sports":[{"name":{"en":"S","sk":"S","de":"S"},"approxKcalPerMinute":100}]}',
      ];

      for (final raw in invalidModules) {
        expect(
          () => DaylogModuleParser.parseJsonString(raw),
          throwsA(isA<DaylogModuleFormatException>()),
          reason: 'Invalid module should be rejected: $raw',
        );
      }
    });

    test('caps items at maxItemsPerCategory (300) and deduplicates duplicates',
        () {
      final foodsJson = List.generate(
        DaylogModulePackage.maxItemsPerCategory + 25,
        (i) => {
          'name': {'en': 'Food $i', 'sk': 'Jedlo $i', 'de': 'Essen $i'},
          'category': 'snack',
          'servingLabel': {'en': '1x', 'sk': '1x', 'de': '1x'},
          'caloriesPerServing': 100,
        },
      );
      final pkg = DaylogModuleParser.parseJsonMap({
        'format': DaylogModulePackage.formatMagic,
        'schemaVersion': 1,
        'id': 'cap.test',
        'name': {'en': 'Cap', 'sk': 'Limit', 'de': 'Limit'},
        'foods': foodsJson,
      });
      expect(pkg.foods.length, DaylogModulePackage.maxItemsPerCategory);

      // Duplicate items within one module and across two modules are deduplicated
      final dupPkg = DaylogModuleParser.parseJsonMap({
        'format': DaylogModulePackage.formatMagic,
        'schemaVersion': 1,
        'id': 'dup.one',
        'name': {'en': 'One', 'sk': 'Jeden', 'de': 'Eins'},
        'foods': [
          {
            'name': {'en': 'Soup', 'sk': 'Polievka', 'de': 'Suppe'},
            'servingLabel': {
              'en': '1 bowl',
              'sk': '1 miska',
              'de': '1 Schüssel'
            },
            'caloriesPerServing': 200,
          },
          {
            'name': {'en': 'soup', 'sk': 'Polievka', 'de': 'Suppe'},
            'servingLabel': {
              'en': '1 bowl',
              'sk': '1 miska',
              'de': '1 Schüssel'
            },
            'caloriesPerServing': 250,
          },
        ],
      });
      expect(dupPkg.foods, hasLength(1));

      final bundle = DaylogModuleActiveBundle.fromInstalled([
        InstalledDaylogModule(
          dbId: 1,
          package: dupPkg,
          isEnabled: true,
          installedAt: DateTime(2026, 12, 30),
          updatedAt: DateTime(2026, 12, 30),
        ),
        InstalledDaylogModule(
          dbId: 2,
          package: dupPkg,
          isEnabled: true,
          installedAt: DateTime(2026, 12, 30),
          updatedAt: DateTime(2026, 12, 30),
        ),
      ]);
      expect(bundle.foods, hasLength(1));
    });
  });

  group('ModuleRepository & Backup v9 integration', () {
    late AppDatabase db;
    late JournalRepository journalRepo;
    late ModuleRepository moduleRepo;
    late BackupService backupService;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      journalRepo = JournalRepository(db);
      moduleRepo = ModuleRepository(db, journalRepo);
      backupService = BackupService(db, journalRepo);
    });

    tearDown(() async {
      await db.close();
    });

    test(
        'installs localized habits without duplicates, updates, toggles & backs up',
        () async {
      final pkg = DaylogModuleParser.parseJsonString(_sampleDlmodJson);

      final first = await moduleRepo.installOrUpdateModule(
        pkg,
        languageCode: 'sk',
      );
      expect(first.wasUpdate, isFalse);
      expect(first.habitsAdded, 1);

      final habitsAfterInstall = await journalRepo.getAllHabits();
      expect(
        habitsAfterInstall.any((h) => h.name == 'Studená sprcha'),
        isTrue,
      );

      // Re-installing same module id in another language does not duplicate habit
      final updatedPkg = DaylogModulePackage(
        id: pkg.id,
        name: pkg.name,
        version: '1.1.0',
        author: pkg.author,
        description: pkg.description,
        foods: pkg.foods,
        sports: pkg.sports,
        habits: pkg.habits,
        caffeineDrinks: pkg.caffeineDrinks,
        dayTags: pkg.dayTags,
      );
      final second = await moduleRepo.installOrUpdateModule(
        updatedPkg,
        languageCode: 'de',
      );
      expect(second.wasUpdate, isTrue);
      expect(second.habitsAdded, 0);

      final installed = await moduleRepo.getAllModules();
      expect(installed, hasLength(1));
      expect(installed.single.version, '1.1.0');

      // Disable module -> active bundle becomes empty
      await moduleRepo.setModuleEnabled(pkg.id, false);
      final afterDisable = await moduleRepo.getAllModules();
      expect(
        DaylogModuleActiveBundle.fromInstalled(afterDisable).isEmpty,
        isTrue,
      );

      // Re-enable and verify export produces valid trilingual .dlmod JSON
      await moduleRepo.setModuleEnabled(pkg.id, true);
      final exported = await moduleRepo.buildExportModule(
        id: 'custom.my-pack',
        name: 'My Pack',
        author: 'Tester',
      );
      final reparsedExport =
          DaylogModuleParser.parseJsonString(exported.toPrettyJson());
      expect(reparsedExport.sports, hasLength(1));
      expect(reparsedExport.caffeineDrinks, hasLength(1));
      expect(reparsedExport.dayTags, hasLength(1));

      // Backup v9 JSON round-trip preserves installedModules
      final backupJson = await backupService.buildJsonExport();
      final parsedBackup = backupService.parseJsonExport(backupJson);
      expect(parsedBackup.schemaVersion, 9);
      expect(parsedBackup.installedModules, hasLength(1));
      expect(parsedBackup.installedModules.single.package.id, pkg.id);

      // Uninstall & restore via backup
      await moduleRepo.uninstallModule(pkg.id);
      expect(await moduleRepo.getAllModules(), isEmpty);

      await backupService.applyJsonImport(parsedBackup, replaceExisting: true);
      final restored = await moduleRepo.getAllModules();
      expect(restored, hasLength(1));
      expect(
          restored.single.localizedName('de'), 'Slowakisches & Winter-Paket');
    });
  });

  group('SmartLogParser with trilingual .dlmod bundle', () {
    test(
        'extracts items via any language/alias and outputs in active app language',
        () {
      final pkg = DaylogModuleParser.parseJsonString(_sampleDlmodJson);
      final bundle = DaylogModuleActiveBundle.fromInstalled([
        InstalledDaylogModule(
          dbId: 1,
          package: pkg,
          isEnabled: true,
          installedAt: DateTime(2026, 12, 30),
          updatedAt: DateTime(2026, 12, 30),
        ),
      ]);

      final result = SmartLogParser.parse(
        'Dnes som lyzoval 60 min, dal som si flat white o 10:00, zjedol halusky a bol som saunoval',
        moduleBundle: bundle,
        languageCode: 'sk',
        now: DateTime(2026, 12, 30, 12, 0),
      );

      expect(result.activities, hasLength(1));
      expect(result.activities.single.note, 'Zjazdové lyžovanie');
      expect(result.activities.single.durationMinutes, 60);
      expect(result.activities.single.estimatedCalories, 480);

      expect(result.caffeineLogs, hasLength(1));
      expect(result.caffeineLogs.single.drinkType, CaffeineDrinkType.custom);
      expect(result.caffeineLogs.single.caffeineMg, 130);
      expect(result.caffeineLogs.single.note, 'Flat White káva');
      expect(result.caffeineLogs.single.timeOfDay, '10:00');

      expect(result.foodLogs, hasLength(1));
      expect(result.foodLogs.single.foodName, 'Bryndzové halušky');
      expect(result.foodLogs.single.servingLabel, '1 tanier (350 g)');
      expect(result.foodLogs.single.totalCalories, 620);

      expect(result.dayTags, contains('Sauna'));
    });
  });

  group('ModulesScreen widget', () {
    testWidgets('displays installed module localized in Slovak',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          appDatabaseProvider.overrideWithValue(db),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('sk'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: ModulesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Zatiaľ žiadne moduly'), findsOneWidget);

      final pkg = DaylogModuleParser.parseJsonString(_sampleDlmodJson);
      await container
          .read(moduleRepositoryProvider)
          .installOrUpdateModule(pkg, languageCode: 'sk');
      await tester.pumpAndSettle();

      expect(find.text('Slovenský a zimný balíček'), findsOneWidget);
      expect(find.textContaining('EN/SK/DE'), findsOneWidget);
    });
  });
}
