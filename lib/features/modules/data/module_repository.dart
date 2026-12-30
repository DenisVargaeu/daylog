import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../shared/models/food_item.dart';
import '../../journal/data/journal_repository.dart';
import '../../settings/data/preferences_repository.dart';
import '../domain/daylog_module.dart';

/// Persists and manages offline `.dlmod` extension packs in SQLite.
class ModuleRepository {
  ModuleRepository(this._db, this._journalRepo);

  final AppDatabase _db;
  final JournalRepository _journalRepo;

  Stream<List<InstalledDaylogModule>> watchAllModules() {
    final query = _db.select(_db.installedModules)
      ..orderBy([
        (t) => OrderingTerm.desc(t.isEnabled),
        (t) => OrderingTerm.asc(t.name),
      ]);
    return query.watch().map((rows) {
      final result = <InstalledDaylogModule>[];
      for (final row in rows) {
        try {
          final pkg = DaylogModuleParser.parseJsonString(row.payloadJson);
          result.add(
            InstalledDaylogModule(
              dbId: row.id,
              package: pkg,
              isEnabled: row.isEnabled,
              installedAt: row.installedAt,
              updatedAt: row.updatedAt,
            ),
          );
        } catch (_) {
          // Skip corrupted or legacy payload gracefully so startup never breaks.
        }
      }
      return List.unmodifiable(result);
    });
  }

  Future<List<InstalledDaylogModule>> getAllModules() async {
    final rows = await (_db.select(_db.installedModules)
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();
    final result = <InstalledDaylogModule>[];
    for (final row in rows) {
      try {
        final pkg = DaylogModuleParser.parseJsonString(row.payloadJson);
        result.add(
          InstalledDaylogModule(
            dbId: row.id,
            package: pkg,
            isEnabled: row.isEnabled,
            installedAt: row.installedAt,
            updatedAt: row.updatedAt,
          ),
        );
      } catch (_) {
        // Ignore corrupted rows.
      }
    }
    return List.unmodifiable(result);
  }

  /// Installs a new `.dlmod` package or updates an existing module with the
  /// same [DaylogModulePackage.id] in place (preserving its enabled state).
  ///
  /// When [importHabits] is true, any habits defined in the module whose
  /// localized names do not yet exist in `Habits` are added automatically
  /// using [languageCode] without duplicates.
  Future<({bool wasUpdate, int habitsAdded})> installOrUpdateModule(
    DaylogModulePackage package, {
    bool importHabits = true,
    String languageCode = 'en',
  }) async {
    final now = DateTime.now();
    final existing = await (_db.select(_db.installedModules)
          ..where((t) => t.moduleId.equals(package.id)))
        .getSingleOrNull();

    final payloadJson = package.toPrettyJson();

    if (existing == null) {
      await _db.into(_db.installedModules).insert(
            InstalledModulesCompanion.insert(
              moduleId: package.id,
              name: package.name.en,
              version: package.version,
              author: package.author,
              description: Value(package.description?.en),
              isEnabled: const Value(true),
              payloadJson: payloadJson,
              installedAt: Value(now),
              updatedAt: Value(now),
            ),
          );
    } else {
      await (_db.update(_db.installedModules)
            ..where((t) => t.id.equals(existing.id)))
          .write(
        InstalledModulesCompanion(
          name: Value(package.name.en),
          version: Value(package.version),
          author: Value(package.author),
          description: Value(package.description?.en),
          payloadJson: Value(payloadJson),
          updatedAt: Value(now),
        ),
      );
    }

    var habitsAdded = 0;
    if (importHabits && package.habits.isNotEmpty) {
      final existingHabits = await _db.select(_db.habits).get();
      final existingLower = {
        for (final h in existingHabits) h.name.trim().toLowerCase(),
      };
      for (final h in package.habits) {
        final alreadyHasVariant = h.name.allVariants
            .any((v) => existingLower.contains(v.trim().toLowerCase()));
        if (!alreadyHasVariant) {
          final chosenName = h.localizedName(languageCode);
          existingLower.add(chosenName.trim().toLowerCase());
          await _journalRepo.createHabit(name: chosenName, iconKey: h.iconKey);
          habitsAdded++;
        }
      }
    }

    return (wasUpdate: existing != null, habitsAdded: habitsAdded);
  }

  Future<void> setModuleEnabled(String moduleId, bool enabled) async {
    await (_db.update(_db.installedModules)
          ..where((t) => t.moduleId.equals(moduleId)))
        .write(
      InstalledModulesCompanion(
        isEnabled: Value(enabled),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> uninstallModule(String moduleId) async {
    await (_db.delete(_db.installedModules)
          ..where((t) => t.moduleId.equals(moduleId)))
        .go();
  }

  /// Builds a valid trilingual `.dlmod` package from the user's custom food
  /// items, active habits, and any currently enabled module sports / caffeine
  /// drinks / day tags so users can package and share their personal setup.
  Future<DaylogModulePackage> buildExportModule({
    required String id,
    required String name,
    required String author,
    String? description,
    bool includeCustomFoods = true,
    bool includeHabits = true,
    bool includeModuleExtras = true,
  }) async {
    final foods = <DaylogModuleFood>[];
    if (includeCustomFoods) {
      final allFoods = await _db.select(_db.foodItems).get();
      for (final f in allFoods) {
        if (!f.isArchived && f.isCustom) {
          foods.add(
            DaylogModuleFood(
              name: LocalizedModuleText.uniform(f.name),
              category: FoodCategory.fromKey(f.category),
              servingLabel: LocalizedModuleText.uniform(f.servingLabel),
              caloriesPerServing: f.caloriesPerServing,
            ),
          );
        }
      }
    }

    final habits = <DaylogModuleHabit>[];
    if (includeHabits) {
      final allHabits = await (_db.select(_db.habits)
            ..where((t) => t.isArchived.equals(false))
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .get();
      for (final h in allHabits) {
        habits.add(
          DaylogModuleHabit(
            name: LocalizedModuleText.uniform(h.name),
            iconKey: h.iconKey,
          ),
        );
      }
    }

    final sports = <DaylogModuleSport>[];
    final caffeineDrinks = <DaylogModuleCaffeineDrink>[];
    final dayTags = <DaylogModuleDayTag>[];
    if (includeModuleExtras) {
      final active = DaylogModuleActiveBundle.fromInstalled(
        await getAllModules(),
      );
      sports.addAll(active.sports);
      caffeineDrinks.addAll(active.caffeineDrinks);
      dayTags.addAll(active.dayTags);
    }

    return DaylogModulePackage(
      id: id,
      name: LocalizedModuleText.uniform(name),
      version: '1.0.0',
      author: author,
      description:
          description != null ? LocalizedModuleText.uniform(description) : null,
      tags: const ['custom'],
      foods: List.unmodifiable(foods),
      sports: List.unmodifiable(sports),
      habits: List.unmodifiable(habits),
      caffeineDrinks: List.unmodifiable(caffeineDrinks),
      dayTags: List.unmodifiable(dayTags),
    );
  }
}

final moduleRepositoryProvider = Provider<ModuleRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final journalRepo = ref.watch(journalRepositoryProvider);
  return ModuleRepository(db, journalRepo);
});

final installedModulesProvider =
    StreamProvider<List<InstalledDaylogModule>>((ref) {
  return ref.watch(moduleRepositoryProvider).watchAllModules();
});

final activeModuleBundleProvider = Provider<DaylogModuleActiveBundle>((ref) {
  final modules = ref.watch(installedModulesProvider).valueOrNull;
  if (modules == null || modules.isEmpty) {
    return DaylogModuleActiveBundle.empty;
  }
  return DaylogModuleActiveBundle.fromInstalled(modules);
});

/// Unified active food catalog merging SQLite `FoodItems` with foods from all
/// currently enabled `.dlmod` packs localized to the active app language.
final effectiveFoodCatalogProvider = Provider<List<FoodCatalogItem>>((ref) {
  final dbFoods = ref.watch(activeFoodItemsProvider).valueOrNull ??
      const <FoodCatalogItem>[];
  final bundle = ref.watch(activeModuleBundleProvider);
  if (bundle.foods.isEmpty) return dbFoods;

  final langCode =
      ref.watch(userPreferencesProvider.select((p) => p.language.code));
  final existingNames = {for (final f in dbFoods) f.name.toLowerCase()};
  final modFoods = bundle.toSyntheticFoodCatalogItems(
    langCode: langCode,
    existingLowerNames: existingNames,
  );
  return List.unmodifiable([...dbFoods, ...modFoods]);
});
