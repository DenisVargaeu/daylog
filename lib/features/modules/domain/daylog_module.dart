import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../shared/models/activity_type.dart';
import '../../../shared/models/caffeine_and_tags.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/food_item.dart';

/// Exception thrown when a `.dlmod` file fails structure, translation, or
/// bounds validation.
class DaylogModuleFormatException implements Exception {
  const DaylogModuleFormatException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Mandatory trilingual text required for every `.dlmod` module metadata field
/// and item (`en` English, `sk` Slovak, `de` German).
@immutable
class LocalizedModuleText {
  const LocalizedModuleText({
    required this.en,
    required this.sk,
    required this.de,
  });

  /// Convenience factory when packaging a single user-authored string into a
  /// valid trilingual `.dlmod` export.
  factory LocalizedModuleText.uniform(String value) => LocalizedModuleText(
        en: value,
        sk: value,
        de: value,
      );

  final String en;
  final String sk;
  final String de;

  String forLanguage(String langCode) {
    return switch (langCode.toLowerCase()) {
      'sk' => sk,
      'de' => de,
      _ => en,
    };
  }

  /// All 3 language variants (deduplicated) for multilingual Smart Log & search.
  List<String> get allVariants {
    final out = <String>[];
    final seen = <String>{};
    for (final v in [en, sk, de]) {
      if (seen.add(v.toLowerCase())) out.add(v);
    }
    return List.unmodifiable(out);
  }

  Map<String, String> toJson() => {
        'en': en,
        'sk': sk,
        'de': de,
      };

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is LocalizedModuleText &&
            en == other.en &&
            sk == other.sk &&
            de == other.de;
  }

  @override
  int get hashCode => Object.hash(en, sk, de);
}

/// Curated safe icon registry for `.dlmod` sports, caffeine drinks, and tags.
abstract final class ModuleIcons {
  static const Map<String, IconData> sports = {
    'sport': Icons.sports_rounded,
    'ski': Icons.downhill_skiing_rounded,
    'snowboard': Icons.snowboarding_rounded,
    'skate': Icons.ice_skating_rounded,
    'climb': Icons.terrain_rounded,
    'martial': Icons.sports_martial_arts_rounded,
    'box': Icons.sports_mma_rounded,
    'tennis': Icons.sports_tennis_rounded,
    'soccer': Icons.sports_soccer_rounded,
    'basketball': Icons.sports_basketball_rounded,
    'volleyball': Icons.sports_volleyball_rounded,
    'swim': Icons.pool_rounded,
    'kayak': Icons.kayaking_rounded,
    'surf': Icons.surfing_rounded,
    'row': Icons.rowing_rounded,
    'run': Icons.directions_run_rounded,
    'cycle': Icons.directions_bike_rounded,
    'walk': Icons.directions_walk_rounded,
    'gym': Icons.fitness_center_rounded,
    'yoga': Icons.self_improvement_rounded,
    'dance': Icons.music_note_rounded,
    'golf': Icons.sports_golf_rounded,
    'hockey': Icons.sports_hockey_rounded,
    'bolt': Icons.bolt_rounded,
  };

  static const Map<String, IconData> caffeine = {
    'coffee': Icons.coffee_rounded,
    'cafe': Icons.local_cafe_rounded,
    'latte': Icons.coffee_maker_rounded,
    'tea': Icons.emoji_food_beverage_rounded,
    'matcha': Icons.eco_rounded,
    'energy': Icons.bolt_rounded,
    'drink': Icons.local_drink_rounded,
    'ice': Icons.ac_unit_rounded,
  };

  static const Map<String, IconData> tags = {
    'tag': Icons.label_outline_rounded,
    'spa': Icons.spa_outlined,
    'sun': Icons.wb_sunny_rounded,
    'moon': Icons.bedtime_outlined,
    'heart': Icons.favorite_outline_rounded,
    'bolt': Icons.bolt_rounded,
    'work': Icons.work_outline_rounded,
    'study': Icons.school_outlined,
    'music': Icons.headphones_rounded,
    'nature': Icons.park_rounded,
    'home': Icons.home_outlined,
    'travel': Icons.flight_outlined,
    'social': Icons.groups_rounded,
    'health': Icons.healing_outlined,
    'water': Icons.water_drop_outlined,
  };

  static IconData sportIcon(String key) =>
      sports[key.trim().toLowerCase()] ?? Icons.sports_rounded;

  static IconData caffeineIcon(String key) =>
      caffeine[key.trim().toLowerCase()] ?? Icons.local_cafe_rounded;

  static IconData tagIcon(String key) =>
      tags[key.trim().toLowerCase()] ?? Icons.label_outline_rounded;
}

@immutable
class DaylogModuleFood {
  const DaylogModuleFood({
    required this.name,
    required this.category,
    required this.servingLabel,
    required this.caloriesPerServing,
    this.aliases = const [],
  });

  final LocalizedModuleText name;
  final FoodCategory category;
  final LocalizedModuleText servingLabel;
  final int caloriesPerServing;
  final List<String> aliases;

  String localizedName(String langCode) => name.forLanguage(langCode);
  String localizedServingLabel(String langCode) =>
      servingLabel.forLanguage(langCode);

  Map<String, dynamic> toJson() => {
        'name': name.toJson(),
        'category': category.key,
        'servingLabel': servingLabel.toJson(),
        'caloriesPerServing': caloriesPerServing,
        if (aliases.isNotEmpty) 'aliases': aliases,
      };
}

@immutable
class DaylogModuleSport {
  const DaylogModuleSport({
    required this.name,
    required this.iconKey,
    required this.approxKcalPerMinute,
    this.aliases = const [],
  });

  final LocalizedModuleText name;
  final String iconKey;
  final double approxKcalPerMinute;
  final List<String> aliases;

  IconData get icon => ModuleIcons.sportIcon(iconKey);
  String localizedName(String langCode) => name.forLanguage(langCode);

  double kcalPerMinute({
    ActivityIntensity? intensity,
    double? weightKg,
  }) {
    final multiplier = intensity?.calorieMultiplier ?? 1.0;
    final weightScale = weightKg != null
        ? weightKg.clamp(25.0, 250.0) / ActivityType.referenceWeightKg
        : 1.0;
    return approxKcalPerMinute * multiplier * weightScale;
  }

  int estimateCalories(
    int durationMinutes, {
    ActivityIntensity? intensity,
    double? weightKg,
  }) {
    if (durationMinutes <= 0) return 0;
    return (kcalPerMinute(intensity: intensity, weightKg: weightKg) *
            durationMinutes)
        .round();
  }

  Map<String, dynamic> toJson() => {
        'name': name.toJson(),
        'icon': iconKey,
        'approxKcalPerMinute': approxKcalPerMinute,
        if (aliases.isNotEmpty) 'aliases': aliases,
      };
}

@immutable
class DaylogModuleHabit {
  const DaylogModuleHabit({
    required this.name,
    required this.iconKey,
  });

  final LocalizedModuleText name;
  final String iconKey;

  IconData get icon => HabitDefinition.habitIconForKey(iconKey);
  String localizedName(String langCode) => name.forLanguage(langCode);

  Map<String, dynamic> toJson() => {
        'name': name.toJson(),
        'icon': iconKey,
      };
}

@immutable
class DaylogModuleCaffeineDrink {
  const DaylogModuleCaffeineDrink({
    required this.name,
    required this.caffeineMg,
    required this.iconKey,
    this.aliases = const [],
  });

  final LocalizedModuleText name;
  final int caffeineMg;
  final String iconKey;
  final List<String> aliases;

  IconData get icon => ModuleIcons.caffeineIcon(iconKey);
  String localizedName(String langCode) => name.forLanguage(langCode);

  Map<String, dynamic> toJson() => {
        'name': name.toJson(),
        'caffeineMg': caffeineMg,
        'icon': iconKey,
        if (aliases.isNotEmpty) 'aliases': aliases,
      };
}

@immutable
class DaylogModuleDayTag {
  const DaylogModuleDayTag({
    required this.name,
    required this.category,
    required this.iconKey,
    this.aliases = const [],
  });

  final LocalizedModuleText name;
  final DayTagCategory category;
  final String iconKey;
  final List<String> aliases;

  IconData get icon => ModuleIcons.tagIcon(iconKey);
  String localizedName(String langCode) => name.forLanguage(langCode);

  Map<String, dynamic> toJson() => {
        'name': name.toJson(),
        'category': category.name,
        'icon': iconKey,
        if (aliases.isNotEmpty) 'aliases': aliases,
      };
}

/// Complete validated `.dlmod` package requiring mandatory English (`en`),
/// Slovak (`sk`), and German (`de`) translations for every item and header.
@immutable
class DaylogModulePackage {
  const DaylogModulePackage({
    required this.id,
    required this.name,
    required this.version,
    required this.author,
    this.description,
    this.tags = const [],
    this.foods = const [],
    this.sports = const [],
    this.habits = const [],
    this.caffeineDrinks = const [],
    this.dayTags = const [],
  });

  static const String formatMagic = 'daylog.module';
  static const int currentSchemaVersion = 1;
  static const int maxFileBytes = 2 * 1024 * 1024; // 2 MB DoS guard
  static const int maxItemsPerCategory = 300;
  static const List<String> requiredLanguages = ['en', 'sk', 'de'];

  final String id;
  final LocalizedModuleText name;
  final String version;
  final String author;
  final LocalizedModuleText? description;
  final List<String> tags;
  final List<DaylogModuleFood> foods;
  final List<DaylogModuleSport> sports;
  final List<DaylogModuleHabit> habits;
  final List<DaylogModuleCaffeineDrink> caffeineDrinks;
  final List<DaylogModuleDayTag> dayTags;

  String localizedName(String langCode) => name.forLanguage(langCode);
  String? localizedDescription(String langCode) =>
      description?.forLanguage(langCode);

  int get totalItemCount =>
      foods.length +
      sports.length +
      habits.length +
      caffeineDrinks.length +
      dayTags.length;

  Map<String, dynamic> toJson() => {
        'format': formatMagic,
        'schemaVersion': currentSchemaVersion,
        'id': id,
        'name': name.toJson(),
        'version': version,
        'author': author,
        if (description != null) 'description': description!.toJson(),
        if (tags.isNotEmpty) 'tags': tags,
        if (foods.isNotEmpty) 'foods': [for (final f in foods) f.toJson()],
        if (sports.isNotEmpty) 'sports': [for (final s in sports) s.toJson()],
        if (habits.isNotEmpty) 'habits': [for (final h in habits) h.toJson()],
        if (caffeineDrinks.isNotEmpty)
          'caffeineDrinks': [for (final c in caffeineDrinks) c.toJson()],
        if (dayTags.isNotEmpty)
          'dayTags': [for (final t in dayTags) t.toJson()],
      };

  String toPrettyJson() => const JsonEncoder.withIndent('  ').convert(toJson());
}

/// Persisted installed module record loaded from SQLite.
@immutable
class InstalledDaylogModule {
  const InstalledDaylogModule({
    required this.dbId,
    required this.package,
    required this.isEnabled,
    required this.installedAt,
    required this.updatedAt,
  });

  final int dbId;
  final DaylogModulePackage package;
  final bool isEnabled;
  final DateTime installedAt;
  final DateTime updatedAt;

  String get id => package.id;
  String localizedName(String langCode) => package.localizedName(langCode);
  String? localizedDescription(String langCode) =>
      package.localizedDescription(langCode);
  String get version => package.version;
  String get author => package.author;
}

/// Flattened, deduplicated runtime bundle built from all currently enabled
/// `.dlmod` packages.
@immutable
class DaylogModuleActiveBundle {
  const DaylogModuleActiveBundle({
    this.foods = const [],
    this.sports = const [],
    this.habits = const [],
    this.caffeineDrinks = const [],
    this.dayTags = const [],
    this.enabledModuleCount = 0,
  });

  static const DaylogModuleActiveBundle empty = DaylogModuleActiveBundle();

  final List<DaylogModuleFood> foods;
  final List<DaylogModuleSport> sports;
  final List<DaylogModuleHabit> habits;
  final List<DaylogModuleCaffeineDrink> caffeineDrinks;
  final List<DaylogModuleDayTag> dayTags;
  final int enabledModuleCount;

  bool get isEmpty =>
      foods.isEmpty &&
      sports.isEmpty &&
      habits.isEmpty &&
      caffeineDrinks.isEmpty &&
      dayTags.isEmpty;

  /// Converts active module foods into synthetic [FoodCatalogItem] entries
  /// localized to [langCode], using negative IDs so [FoodLogItem.fromCatalog]
  /// stores `foodItemId: null` (FK-safe).
  List<FoodCatalogItem> toSyntheticFoodCatalogItems({
    required String langCode,
    Set<String> existingLowerNames = const {},
  }) {
    final result = <FoodCatalogItem>[];
    final seen = Set<String>.from(existingLowerNames);
    var syntheticId = -1;
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    for (final f in foods) {
      final localized = f.localizedName(langCode);
      final key = localized.toLowerCase();
      if (!seen.add(key)) continue;
      result.add(
        FoodCatalogItem(
          id: syntheticId--,
          name: localized,
          category: f.category,
          servingLabel: f.localizedServingLabel(langCode),
          caloriesPerServing: f.caloriesPerServing,
          isCustom: false,
          isArchived: false,
          createdAt: epoch,
        ),
      );
    }
    return List.unmodifiable(result);
  }

  /// Looks up a module day tag icon by case-insensitive tag name in any of the
  /// 3 supported languages.
  IconData? tagIconFor(String tagName) {
    final lower = tagName.trim().toLowerCase();
    for (final t in dayTags) {
      if (t.name.en.toLowerCase() == lower ||
          t.name.sk.toLowerCase() == lower ||
          t.name.de.toLowerCase() == lower) {
        return t.icon;
      }
    }
    return null;
  }

  static DaylogModuleActiveBundle fromInstalled(
    List<InstalledDaylogModule> modules,
  ) {
    final foods = <DaylogModuleFood>[];
    final seenFoods = <String>{};

    final sports = <DaylogModuleSport>[];
    final seenSports = <String>{};

    final habits = <DaylogModuleHabit>[];
    final seenHabits = <String>{};

    final caffeineDrinks = <DaylogModuleCaffeineDrink>[];
    final seenCaffeine = <String>{};

    final dayTags = <DaylogModuleDayTag>[];
    final seenTags = <String>{};

    var enabledCount = 0;

    for (final mod in modules) {
      if (!mod.isEnabled) continue;
      enabledCount++;
      final pkg = mod.package;

      for (final f in pkg.foods) {
        if (seenFoods.add(f.name.en.toLowerCase())) foods.add(f);
      }
      for (final s in pkg.sports) {
        if (seenSports.add(s.name.en.toLowerCase())) sports.add(s);
      }
      for (final h in pkg.habits) {
        if (seenHabits.add(h.name.en.toLowerCase())) habits.add(h);
      }
      for (final c in pkg.caffeineDrinks) {
        if (seenCaffeine.add(c.name.en.toLowerCase())) caffeineDrinks.add(c);
      }
      for (final t in pkg.dayTags) {
        if (seenTags.add(t.name.en.toLowerCase())) dayTags.add(t);
      }
    }

    return DaylogModuleActiveBundle(
      foods: List.unmodifiable(foods),
      sports: List.unmodifiable(sports),
      habits: List.unmodifiable(habits),
      caffeineDrinks: List.unmodifiable(caffeineDrinks),
      dayTags: List.unmodifiable(dayTags),
      enabledModuleCount: enabledCount,
    );
  }
}

/// Strictly validates and parses `.dlmod` JSON files (data-only, zero code).
///
/// Enforces mandatory English (`en`), Slovak (`sk`), and German (`de`)
/// translations on the module header and every single item.
abstract final class DaylogModuleParser {
  static final RegExp _idRegex = RegExp(r'^[a-z0-9][a-z0-9._-]{1,63}$');

  static DaylogModulePackage parseJsonString(String raw) {
    if (utf8.encode(raw).length > DaylogModulePackage.maxFileBytes) {
      throw const DaylogModuleFormatException(
        'Module file is too large (maximum 2 MB).',
      );
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      throw const DaylogModuleFormatException(
        'Invalid .dlmod file: could not parse JSON.',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const DaylogModuleFormatException(
        'Invalid .dlmod file: root must be a JSON object.',
      );
    }
    return parseJsonMap(decoded);
  }

  static DaylogModulePackage parseJsonMap(Map<String, dynamic> map) {
    final format = map['format'];
    if (format != DaylogModulePackage.formatMagic) {
      throw const DaylogModuleFormatException(
        'Not a Daylog module file (expected format "daylog.module").',
      );
    }

    final schemaVersion = _readInt(map['schemaVersion']);
    if (schemaVersion == null ||
        schemaVersion < 1 ||
        schemaVersion > DaylogModulePackage.currentSchemaVersion) {
      throw DaylogModuleFormatException(
        'Unsupported module schemaVersion: ${map['schemaVersion']}.',
      );
    }

    final id = _cleanString(map['id'], maxLen: 64)?.toLowerCase();
    if (id == null || !_idRegex.hasMatch(id)) {
      throw const DaylogModuleFormatException(
        'Module "id" must be 2–64 lowercase letters, digits, dots, hyphens, or underscores.',
      );
    }

    final name = _requireLocalizedText(
      map['name'],
      fieldLabel: 'Module "name"',
      maxLen: 80,
    );

    final version = _cleanString(map['version'], maxLen: 32) ?? '1.0.0';
    final author = _cleanString(map['author'], maxLen: 80) ?? 'Community';
    final description = map['description'] == null
        ? null
        : _requireLocalizedText(
            map['description'],
            fieldLabel: 'Module "description"',
            maxLen: 400,
          );
    final tags = _readStringList(map['tags'], maxItems: 12, maxLen: 24);

    final foods = _parseFoods(map['foods']);
    final sports = _parseSports(map['sports']);
    final habits = _parseHabits(map['habits']);
    final caffeineDrinks = _parseCaffeineDrinks(map['caffeineDrinks']);
    final dayTags = _parseDayTags(map['dayTags']);

    final pkg = DaylogModulePackage(
      id: id,
      name: name,
      version: version,
      author: author,
      description: description,
      tags: tags,
      foods: foods,
      sports: sports,
      habits: habits,
      caffeineDrinks: caffeineDrinks,
      dayTags: dayTags,
    );

    if (pkg.totalItemCount == 0) {
      throw const DaylogModuleFormatException(
        'Module does not contain any foods, sports, habits, caffeine drinks, or tags.',
      );
    }
    return pkg;
  }

  /// Strictly requires an object `{"en": "...", "sk": "...", "de": "..."}` with
  /// non-empty strings for all three languages.
  static LocalizedModuleText _requireLocalizedText(
    dynamic raw, {
    required String fieldLabel,
    required int maxLen,
    bool sanitizeAsTag = false,
  }) {
    if (raw is! Map<String, dynamic>) {
      throw DaylogModuleFormatException(
        '$fieldLabel must be a localized object with mandatory "en", "sk", and "de" translations.',
      );
    }

    String extract(String lang) {
      var cleaned = _cleanString(raw[lang], maxLen: maxLen);
      if (cleaned != null && sanitizeAsTag) {
        cleaned = DayTagCodec.sanitizeTag(cleaned);
      }
      if (cleaned == null) {
        throw DaylogModuleFormatException(
          '$fieldLabel is missing a non-empty "$lang" translation (required: en, sk, de).',
        );
      }
      return cleaned;
    }

    return LocalizedModuleText(
      en: extract('en'),
      sk: extract('sk'),
      de: extract('de'),
    );
  }

  static List<DaylogModuleFood> _parseFoods(dynamic raw) {
    if (raw == null) return const [];
    if (raw is! List) {
      throw const DaylogModuleFormatException('"foods" must be a JSON array.');
    }
    final result = <DaylogModuleFood>[];
    final seen = <String>{};
    var idx = 0;
    for (final item in raw.take(DaylogModulePackage.maxItemsPerCategory)) {
      idx++;
      if (item is! Map<String, dynamic>) {
        throw DaylogModuleFormatException('Food #$idx must be a JSON object.');
      }
      final name = _requireLocalizedText(
        item['name'],
        fieldLabel: 'Food #$idx "name"',
        maxLen: 80,
      );
      final servingLabel = _requireLocalizedText(
        item['servingLabel'],
        fieldLabel: 'Food #$idx "servingLabel"',
        maxLen: 48,
      );
      final kcal = _readInt(item['caloriesPerServing']);
      if (kcal == null || kcal < 0 || kcal > 5000) {
        throw DaylogModuleFormatException(
          'Food #$idx (${name.en}) has invalid "caloriesPerServing" (0–5000).',
        );
      }
      if (!seen.add(name.en.toLowerCase())) continue;
      final category = FoodCategory.fromKey(
          _cleanString(item['category'], maxLen: 24) ?? '');
      final aliases =
          _readStringList(item['aliases'], maxItems: 12, maxLen: 48);
      result.add(
        DaylogModuleFood(
          name: name,
          category: category,
          servingLabel: servingLabel,
          caloriesPerServing: kcal,
          aliases: aliases,
        ),
      );
    }
    return List.unmodifiable(result);
  }

  static List<DaylogModuleSport> _parseSports(dynamic raw) {
    if (raw == null) return const [];
    if (raw is! List) {
      throw const DaylogModuleFormatException('"sports" must be a JSON array.');
    }
    final result = <DaylogModuleSport>[];
    final seen = <String>{};
    var idx = 0;
    for (final item in raw.take(DaylogModulePackage.maxItemsPerCategory)) {
      idx++;
      if (item is! Map<String, dynamic>) {
        throw DaylogModuleFormatException('Sport #$idx must be a JSON object.');
      }
      final name = _requireLocalizedText(
        item['name'],
        fieldLabel: 'Sport #$idx "name"',
        maxLen: 60,
      );
      final kcalPerMin = _readDouble(item['approxKcalPerMinute']);
      if (kcalPerMin == null || kcalPerMin < 0.5 || kcalPerMin > 30.0) {
        throw DaylogModuleFormatException(
          'Sport #$idx (${name.en}) has invalid "approxKcalPerMinute" (0.5–30.0).',
        );
      }
      if (!seen.add(name.en.toLowerCase())) continue;
      final iconKey =
          (_cleanString(item['icon'], maxLen: 24) ?? 'sport').toLowerCase();
      final aliases =
          _readStringList(item['aliases'], maxItems: 12, maxLen: 48);
      result.add(
        DaylogModuleSport(
          name: name,
          iconKey: iconKey,
          approxKcalPerMinute: double.parse(kcalPerMin.toStringAsFixed(1)),
          aliases: aliases,
        ),
      );
    }
    return List.unmodifiable(result);
  }

  static List<DaylogModuleHabit> _parseHabits(dynamic raw) {
    if (raw == null) return const [];
    if (raw is! List) {
      throw const DaylogModuleFormatException('"habits" must be a JSON array.');
    }
    final result = <DaylogModuleHabit>[];
    final seen = <String>{};
    var idx = 0;
    for (final item in raw.take(DaylogModulePackage.maxItemsPerCategory)) {
      idx++;
      if (item is! Map<String, dynamic>) {
        throw DaylogModuleFormatException('Habit #$idx must be a JSON object.');
      }
      final name = _requireLocalizedText(
        item['name'],
        fieldLabel: 'Habit #$idx "name"',
        maxLen: 64,
      );
      if (!seen.add(name.en.toLowerCase())) continue;
      final rawIcon =
          (_cleanString(item['icon'], maxLen: 24) ?? 'check').toLowerCase();
      final iconKey = HabitDefinition.availableIcons.containsKey(rawIcon)
          ? rawIcon
          : 'check';
      result.add(DaylogModuleHabit(name: name, iconKey: iconKey));
    }
    return List.unmodifiable(result);
  }

  static List<DaylogModuleCaffeineDrink> _parseCaffeineDrinks(dynamic raw) {
    if (raw == null) return const [];
    if (raw is! List) {
      throw const DaylogModuleFormatException(
        '"caffeineDrinks" must be a JSON array.',
      );
    }
    final result = <DaylogModuleCaffeineDrink>[];
    final seen = <String>{};
    var idx = 0;
    for (final item in raw.take(DaylogModulePackage.maxItemsPerCategory)) {
      idx++;
      if (item is! Map<String, dynamic>) {
        throw DaylogModuleFormatException(
          'Caffeine drink #$idx must be a JSON object.',
        );
      }
      final name = _requireLocalizedText(
        item['name'],
        fieldLabel: 'Caffeine drink #$idx "name"',
        maxLen: 60,
      );
      final mg = _readInt(item['caffeineMg']);
      if (mg == null || mg < 1 || mg > 1000) {
        throw DaylogModuleFormatException(
          'Caffeine drink #$idx (${name.en}) has invalid "caffeineMg" (1–1000).',
        );
      }
      if (!seen.add(name.en.toLowerCase())) continue;
      final iconKey =
          (_cleanString(item['icon'], maxLen: 24) ?? 'coffee').toLowerCase();
      final aliases =
          _readStringList(item['aliases'], maxItems: 12, maxLen: 48);
      result.add(
        DaylogModuleCaffeineDrink(
          name: name,
          caffeineMg: mg,
          iconKey: iconKey,
          aliases: aliases,
        ),
      );
    }
    return List.unmodifiable(result);
  }

  static List<DaylogModuleDayTag> _parseDayTags(dynamic raw) {
    if (raw == null) return const [];
    if (raw is! List) {
      throw const DaylogModuleFormatException(
          '"dayTags" must be a JSON array.');
    }
    final result = <DaylogModuleDayTag>[];
    final seen = <String>{};
    var idx = 0;
    for (final item in raw.take(DaylogModulePackage.maxItemsPerCategory)) {
      idx++;
      if (item is! Map<String, dynamic>) {
        throw DaylogModuleFormatException(
            'Day tag #$idx must be a JSON object.');
      }
      final name = _requireLocalizedText(
        item['name'],
        fieldLabel: 'Day tag #$idx "name"',
        maxLen: DayTagCodec.maxTagLength,
        sanitizeAsTag: true,
      );
      if (!seen.add(name.en.toLowerCase())) continue;
      final catStr = (_cleanString(item['category'], maxLen: 16) ?? 'context')
          .toLowerCase();
      final category = switch (catStr) {
        'body' => DayTagCategory.body,
        'mind' => DayTagCategory.mind,
        _ => DayTagCategory.context,
      };
      final iconKey =
          (_cleanString(item['icon'], maxLen: 24) ?? 'tag').toLowerCase();
      final aliases =
          _readStringList(item['aliases'], maxItems: 12, maxLen: 48);
      result.add(
        DaylogModuleDayTag(
          name: name,
          category: category,
          iconKey: iconKey,
          aliases: aliases,
        ),
      );
    }
    return List.unmodifiable(result);
  }

  static String? _cleanString(dynamic raw, {required int maxLen}) {
    if (raw is! String) return null;
    final cleaned = raw.replaceAll(RegExp(r'[\r\n\t]+'), ' ').trim();
    if (cleaned.isEmpty) return null;
    if (cleaned.length > maxLen) {
      return cleaned.substring(0, maxLen).trim();
    }
    return cleaned;
  }

  static int? _readInt(dynamic raw) {
    if (raw is int) return raw;
    if (raw is double) return raw.round();
    if (raw is String) return int.tryParse(raw.trim());
    return null;
  }

  static double? _readDouble(dynamic raw) {
    if (raw is double) return raw;
    if (raw is int) return raw.toDouble();
    if (raw is String) return double.tryParse(raw.trim().replaceAll(',', '.'));
    return null;
  }

  static List<String> _readStringList(
    dynamic raw, {
    required int maxItems,
    required int maxLen,
  }) {
    if (raw is! List) return const [];
    final out = <String>[];
    final seen = <String>{};
    for (final entry in raw) {
      final clean = _cleanString(entry, maxLen: maxLen);
      if (clean != null && seen.add(clean.toLowerCase())) {
        out.add(clean);
        if (out.length >= maxItems) break;
      }
    }
    return List.unmodifiable(out);
  }
}
