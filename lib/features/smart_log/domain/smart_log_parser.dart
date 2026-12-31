import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/utils/unit_converter.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/models/activity_type.dart';
import '../../../shared/models/book_item.dart';
import '../../../shared/models/caffeine_and_tags.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/food_item.dart';
import '../../../shared/models/medication_item.dart';
import '../../../shared/models/mood_level.dart';
import '../../../shared/models/sleep_quality.dart';
import '../../modules/domain/daylog_module.dart';

/// Structured daily journal items extracted offline from a free-form natural
/// language sentence (supporting Slovak, English, and German, with or without
/// diacritics).
///
/// Strictly deterministic and bounded by [DaylogValidators] — never invents
/// numbers that were not expressed in the input text.
@immutable
class SmartLogParseResult {
  const SmartLogParseResult({
    this.hydrationDeltaMl,
    this.sleepMinutes,
    this.sleepQuality,
    this.mood,
    this.weightKg,
    this.heightCm,
    this.steps,
    this.pulseBpm,
    this.screenTimeMinutes,
    this.caffeineLogs = const [],
    this.activities = const [],
    this.foodLogs = const [],
    this.dayTags = const [],
    this.readingLogs = const [],
    this.completedHabits = const [],
    this.medicationLogs = const [],
  });

  final int? hydrationDeltaMl;
  final int? sleepMinutes;
  final SleepQuality? sleepQuality;
  final MoodLevel? mood;
  final double? weightKg;
  final double? heightCm;
  final int? steps;
  final int? pulseBpm;
  final int? screenTimeMinutes;
  final List<CaffeineLogItem> caffeineLogs;
  final List<ActivityItem> activities;
  final List<FoodLogItem> foodLogs;
  final List<String> dayTags;
  final List<BookReadingLogItem> readingLogs;
  final List<HabitDefinition> completedHabits;
  final List<MedicationLogItem> medicationLogs;

  bool get isEmpty => totalDetectedCount == 0;

  int get totalDetectedCount =>
      (hydrationDeltaMl != null ? 1 : 0) +
      (sleepMinutes != null || sleepQuality != null ? 1 : 0) +
      (mood != null ? 1 : 0) +
      (weightKg != null ? 1 : 0) +
      (heightCm != null ? 1 : 0) +
      (steps != null ? 1 : 0) +
      (pulseBpm != null ? 1 : 0) +
      (screenTimeMinutes != null ? 1 : 0) +
      caffeineLogs.length +
      activities.length +
      foodLogs.length +
      dayTags.length +
      readingLogs.length +
      completedHabits.length +
      medicationLogs.length;
}

/// Fast, zero-dependency, 100% offline natural-language parser for Daylog.
abstract final class SmartLogParser {
  static const Map<String, String> _diacriticMap = {
    'á': 'a',
    'ä': 'a',
    'à': 'a',
    'â': 'a',
    'č': 'c',
    'ć': 'c',
    'ď': 'd',
    'é': 'e',
    'ě': 'e',
    'è': 'e',
    'ê': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ĺ': 'l',
    'ľ': 'l',
    'ł': 'l',
    'ň': 'n',
    'ń': 'n',
    'ó': 'o',
    'ô': 'o',
    'ö': 'o',
    'ò': 'o',
    'ŕ': 'r',
    'ř': 'r',
    'š': 's',
    'ś': 's',
    'ť': 't',
    'ú': 'u',
    'ů': 'u',
    'ü': 'u',
    'ù': 'u',
    'ý': 'y',
    'ž': 'z',
    'ź': 'z',
    'ż': 'z',
  };

  /// Normalizes text to lowercase ASCII with `.` decimal separators for
  /// forgiving matching across Slovak, English, and German.
  static String normalize(String raw) {
    final lower = raw.toLowerCase().replaceAll('ß', 'ss');
    final buf = StringBuffer();
    for (var i = 0; i < lower.length; i++) {
      final ch = lower[i];
      buf.write(_diacriticMap[ch] ?? ch);
    }
    // Convert decimal commas between digits (e.g. "7,5h" -> "7.5h").
    return buf
        .toString()
        .replaceAllMapped(
          RegExp(r'(\d),(\d)'),
          (m) => '${m.group(1)}.${m.group(2)}',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Parses [input] into structured, validated journal items.
  static SmartLogParseResult parse(
    String input, {
    List<FoodCatalogItem> foodCatalog = const [],
    List<BookItem> activeBooks = const [],
    List<HabitDefinition> activeHabits = const [],
    List<MedicationItem> activeMedications = const [],
    Set<String> alreadyTakenMedSlots = const {},
    DaylogModuleActiveBundle moduleBundle = DaylogModuleActiveBundle.empty,
    String languageCode = 'en',
    double? userWeightKg,
    DateTime? now,
  }) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return const SmartLogParseResult();

    final norm = normalize(trimmed);
    final clock = now ?? DateTime.now();

    final hydrationMl = _extractHydrationMl(norm);
    final sleep = _extractSleep(norm);
    final mood = _extractMood(norm);
    final weightKg = _extractWeightKg(norm);
    final heightCm = _extractHeightCm(norm);
    final steps = _extractSteps(norm);
    final pulseBpm = _extractPulseBpm(norm);
    final screenTimeMinutes = _extractScreenTimeMinutes(norm);
    final caffeineLogs = _extractCaffeine(
      norm,
      clock,
      moduleDrinks: moduleBundle.caffeineDrinks,
      languageCode: languageCode,
    );
    final activities = _extractActivities(
      norm,
      userWeightKg,
      moduleSports: moduleBundle.sports,
      languageCode: languageCode,
    );
    final foodLogs = _extractFoods(
      norm,
      foodCatalog,
      moduleFoods: moduleBundle.foods,
      languageCode: languageCode,
    );
    final dayTags = _extractDayTags(
      norm,
      moduleTags: moduleBundle.dayTags,
      languageCode: languageCode,
    );
    final readingLogs = _extractReading(norm, activeBooks);
    final completedHabits = _extractCompletedHabits(norm, activeHabits);
    final medicationLogs = _extractMedicationLogs(
      norm,
      activeMedications,
      alreadyTakenMedSlots,
      clock,
    );

    return SmartLogParseResult(
      hydrationDeltaMl: hydrationMl,
      sleepMinutes: sleep.minutes,
      sleepQuality: sleep.quality,
      mood: mood,
      weightKg: weightKg,
      heightCm: heightCm,
      steps: steps,
      pulseBpm: pulseBpm,
      screenTimeMinutes: screenTimeMinutes,
      caffeineLogs: List.unmodifiable(caffeineLogs),
      activities: List.unmodifiable(activities),
      foodLogs: List.unmodifiable(foodLogs),
      dayTags: List.unmodifiable(dayTags),
      readingLogs: List.unmodifiable(readingLogs),
      completedHabits: List.unmodifiable(completedHabits),
      medicationLogs: List.unmodifiable(medicationLogs),
    );
  }

  // ---------------------------------------------------------------------------
  // 1. Hydration
  // ---------------------------------------------------------------------------
  static int? _extractHydrationMl(String norm) {
    var totalMl = 0;

    // Explicit liters near water/drink context OR clear "2l vody" / "1.5 l water"
    final literMatches = RegExp(
      r'(?:vypil\w*|vipil\w*|pil\w*|voda|vody|vodu|vodi|water|wasser|hydrat\w*|drank|drink\w*|getrunken)\s*(?:som\s+|dnes\s+|asi\s+|cca\s+|about\s+|ca\.?\s+){0,3}(\d+(?:\.\d+)?)\s*(l|liter|litr\w*|ml|dl|fl\s*oz|oz)\b|'
      r'\b(\d+(?:\.\d+)?)\s*(l|liter|litr\w*|ml|dl|fl\s*oz|oz)\s*(?:of\s+)?(?:voda|vody|vodu|vodi|water|wasser)\b',
    ).allMatches(norm);

    for (final m in literMatches) {
      final numStr = m.group(1) ?? m.group(3);
      final unit = (m.group(2) ?? m.group(4) ?? '').replaceAll(' ', '');
      final val = double.tryParse(numStr ?? '');
      if (val == null || val <= 0) continue;
      final ml = _volumeToMl(val, unit);
      if (ml > 0 && ml <= DaylogValidators.maxHydrationMl) {
        totalMl += ml;
      }
    }

    // Glasses / cups / bottles of water (e.g. "2 pohare vody", "pohar vody", "3 glasses of water")
    if (totalMl == 0) {
      final glassMatch = RegExp(
        r'(?:(\d+|jeden|jedna|jedno|dva|dve|tri|styri|pat|one|two|three|four|five|ein|eine|zwei|drei|vier)\s+)?(pohar\w*|glass\w*|glas\w*|glaser|flas\w*|bottle\w*|flasche\w*)\s*(?:of\s+)?(?:voda|vody|vodu|vodi|water|wasser)\b',
      ).firstMatch(norm);
      if (glassMatch != null) {
        final count = _parseSmallWordNumber(glassMatch.group(1)) ?? 1;
        final vessel = glassMatch.group(2) ?? '';
        final perVessel =
            vessel.startsWith('flas') || vessel.startsWith('bot') ? 500 : 250;
        totalMl = (count * perVessel).clamp(1, DaylogValidators.maxHydrationMl);
      }
    }

    // Generic mention without quantity (e.g. "dnes som vypil vodu" -> +250 ml)
    if (totalMl == 0) {
      final genericWater = RegExp(
        r'\b(?:vypil\w*|vipil\w*|pil\w*|drank|getrunken)\b[^.,;]{0,24}\b(?:voda|vody|vodu|vodi|water|wasser)\b|'
        r'\b(?:voda|vody|vodu|vodi|water|wasser)\b[^.,;]{0,18}\b(?:vypil\w*|vipil\w*|drank|getrunken)\b',
      ).hasMatch(norm);
      if (genericWater) {
        totalMl = 250;
      }
    }

    if (totalMl <= 0) return null;
    return totalMl.clamp(1, DaylogValidators.maxHydrationMl);
  }

  static int _volumeToMl(double value, String unit) {
    if (unit == 'ml') return value.round();
    if (unit == 'dl') return (value * 100).round();
    if (unit == 'oz' || unit == 'floz') {
      return UnitConverter.flOzToMl(value);
    }
    if (unit == 'l' || unit.startsWith('lit')) {
      return (value * 1000).round();
    }
    return 0;
  }

  // ---------------------------------------------------------------------------
  // 2. Sleep duration & quality
  // ---------------------------------------------------------------------------
  static ({int? minutes, SleepQuality? quality}) _extractSleep(String norm) {
    int? sleepMinutes;

    // Pattern A: "spal som 7h 30m" / "sleep 7h 20min" / "7h 15m gut geschlafen"
    final hmMatch = RegExp(
      r'(?:spal\w*|spanok|spanku|slept|sleep\w*|geschlafen|schlaf\w*)\b[^.,;]{0,24}?(\d{1,2})\s*(?:h|hod\w*|hour\w*|hr\w*|std|stund\w*)\s*(?:a\s+|and\s+|und\s+)?(\d{1,2})\s*(?:m|min\w*)\b|'
      r'\b(\d{1,2})\s*(?:h|hod\w*|hour\w*|hr\w*|std|stund\w*)\s*(\d{1,2})\s*(?:m|min\w*)\b[^.,;]{0,20}?(?:spal\w*|spanok|spanku|slept|sleep\w*|geschlafen|schlaf\w*)\b',
    ).firstMatch(norm);
    if (hmMatch != null) {
      final h = int.tryParse(hmMatch.group(1) ?? hmMatch.group(3) ?? '');
      final m = int.tryParse(hmMatch.group(2) ?? hmMatch.group(4) ?? '');
      if (h != null && m != null) {
        final total = h * 60 + m;
        if (DaylogValidators.isValidSleepMinutes(total)) {
          sleepMinutes = total;
        }
      }
    }

    // Pattern B: "spal som 7.5h" / "spanok 8 hodin" / "7.5h schlecht geschlafen"
    if (sleepMinutes == null) {
      final decMatch = RegExp(
        r'(?:spal\w*|spanok|spanku|slept|sleep\w*|geschlafen|schlaf\w*)\b[^.,;]{0,24}?(\d+(?:\.\d+)?)\s*(?:h|hod\w*|hour\w*|hr\w*|std|stund\w*)\b|'
        r'\b(\d+(?:\.\d+)?)\s*(?:h|hod\w*|hour\w*|hr\w*|std|stund\w*)\b[^.,;]{0,20}?(?:spal\w*|spanok|spanku|slept|sleep\w*|geschlafen|schlaf\w*)\b',
      ).firstMatch(norm);
      if (decMatch != null) {
        final hours = double.tryParse(
          decMatch.group(1) ?? decMatch.group(2) ?? '',
        );
        if (hours != null && hours > 0 && hours <= 24) {
          final total = (hours * 60).round();
          if (DaylogValidators.isValidSleepMinutes(total)) {
            sleepMinutes = total;
          }
        }
      }
    }

    // Sleep quality keywords near sleep context
    SleepQuality? quality;
    if (RegExp(
            r'\b(?:spal\w*|spanok|spanku|slept|sleep\w*|geschlafen|schlaf\w*)\b')
        .hasMatch(norm)) {
      if (RegExp(
        r'\b(?:vyborn\w*|skvel\w*|super|perfekt\w*|restorative|great|deep)\s+(?:spal\w*|spanok|sleep|geschlafen|schlaf)\b|'
        r'\b(?:spal\w*|spanok|slept|sleep|geschlafen)\b[^.,;]{0,24}?\b(?:vyborne|skvele|perfektne|restorative|deeply|super|great)\b(?!\s+(?:nalad\w*|mood|stimmung|den|day|tag|pocit\w*|feeling|trening\w*|workout))',
      ).hasMatch(norm)) {
        quality = SleepQuality.restorative;
      } else if (RegExp(
        r'\b(?:zle|slabo|nekvalitn\w*|prerusovan\w*|poor\w*|terrible|restless|badly|schlecht\w*|unruhig)\s+(?:spal\w*|spanok|sleep|geschlafen|schlaf)\b|'
        r'\b(?:spal\w*|spanok|slept|sleep|geschlafen)\b[^.,;]{0,24}?\b(?:zle|slabo|nekvalitne|prerusovane|poorly|badly|terribly|restless|schlecht|unruhig)\b(?!\s+(?:nalad\w*|mood|stimmung|den|day|tag|pocit\w*|feeling))',
      ).hasMatch(norm)) {
        quality = SleepQuality.restless;
      } else if (RegExp(
        r'\b(?:dobr\w*|kvalitn\w*|good|well|gut\w*)\s+(?:spal\w*|spanok|sleep|geschlafen|schlaf)\b|'
        r'\b(?:spal\w*|spanok|slept|sleep|geschlafen)\b[^.,;]{0,24}?\b(?:dobre|kvalitne|well|good|gut)\b(?!\s+(?:nalad\w*|mood|stimmung|den|day|tag|pocit\w*|feeling))',
      ).hasMatch(norm)) {
        quality = SleepQuality.good;
      }
    }

    return (minutes: sleepMinutes, quality: quality);
  }

  // ---------------------------------------------------------------------------
  // 3. Mood
  // ---------------------------------------------------------------------------
  static MoodLevel? _extractMood(String norm) {
    // Check negated positive mood first ("nie je dobra nalada" / "not good mood")
    if (RegExp(
      r'\b(?:nemam|nie je|not|nicht)\s+(?:dobr\w*|skvel\w*|super|good|great|gut\w*)\s+(?:nalad\w*|mood|stimmung)\b',
    ).hasMatch(norm)) {
      return MoodLevel.low;
    }

    if (RegExp(
      r'\b(?:hrozn\w*|velmi zl\w*|mizern\w*|prisern\w*|terrible|awful|sehr schlecht\w*)\s+(?:nalad\w*|mood|stimmung)\b|'
      r'\b(?:citim sa|feeling|fuhle mich)\s+(?:hrozne|mizerne|terrible|awful|schrecklich)\b',
    ).hasMatch(norm)) {
      return MoodLevel.veryLow;
    }

    if (RegExp(
      r'\b(?:zl\w*|slab\w*|smutn\w*|pod psa|low|bad|sad|schlecht\w*)\s+(?:nalad\w*|mood|stimmung)\b|'
      r'\b(?:citim sa|feeling|fuhle mich)\s+(?:zle|smutn\w*|pod psa|bad|low|down|schlecht)\b',
    ).hasMatch(norm)) {
      return MoodLevel.low;
    }

    if (RegExp(
      r'\b(?:skvel\w*|vyborn\w*|super|uzasn\w*|perfekt\w*|amazing|great|awesome|fantastic|grossartig\w*)\s+(?:nalad\w*|mood|stimmung)\b|'
      r'\b(?:citim sa|feeling|fuhle mich)\s+(?:skvele|vyborne|super|uzasne|great|amazing|super|grossartig)\b',
    ).hasMatch(norm)) {
      return MoodLevel.great;
    }

    if (RegExp(
      r'\b(?:dobr\w*|fajn|pohod\w*|prijemn\w*|good|nice|happy|gut\w*)\s+(?:nalad\w*|mood|stimmung)\b|'
      r'\b(?:citim sa|feeling|fuhle mich)\s+(?:dobre|fajn|good|happy|gut)\b',
    ).hasMatch(norm)) {
      return MoodLevel.good;
    }

    if (RegExp(
      r'\b(?:normaln\w*|priemern\w*|neutral\w*|ok|okay|celkom ujde)\s+(?:nalad\w*|mood|stimmung)\b|'
      r'\b(?:citim sa|feeling|fuhle mich)\s+(?:normalne|neutral|okay|ok)\b',
    ).hasMatch(norm)) {
      return MoodLevel.neutral;
    }

    return null;
  }

  // ---------------------------------------------------------------------------
  // 4. Weight, Height, Steps
  // ---------------------------------------------------------------------------
  static double? _extractWeightKg(String norm) {
    final m = RegExp(
      r'(?:vaha|vahu|vazim|hmotnost|weight|weigh\w*|gewicht|wiege)\b[^.,;]{0,18}?(\d{2,3}(?:\.\d{1,2})?)\s*(kg|lb|lbs)?\b|'
      r'\b(\d{2,3}(?:\.\d{1,2})?)\s*(kg|lb|lbs)\b',
    ).firstMatch(norm);
    if (m == null) return null;
    final rawVal = double.tryParse(m.group(1) ?? m.group(3) ?? '');
    if (rawVal == null) return null;
    final unit = m.group(2) ?? m.group(4) ?? 'kg';
    final kg =
        (unit == 'lb' || unit == 'lbs') ? UnitConverter.lbToKg(rawVal) : rawVal;
    if (!DaylogValidators.isValidWeightKg(kg)) return null;
    return double.parse(kg.toStringAsFixed(1));
  }

  static double? _extractHeightCm(String norm) {
    final m = RegExp(
      r'(?:vyska|vysku|meriam|height|grosse|gross)\b[^.,;]{0,18}?(\d{2,3}(?:\.\d)?)\s*(cm)?\b',
    ).firstMatch(norm);
    if (m == null) return null;
    final cm = double.tryParse(m.group(1) ?? '');
    if (cm == null || !DaylogValidators.isValidHeightCm(cm)) return null;
    return double.parse(cm.toStringAsFixed(1));
  }

  static int? _extractSteps(String norm) {
    final m = RegExp(
      r'\b(\d{1,6})\s*(?:krokov|kroky|krok|steps|step|schritte|schritten)\b|'
      r'\b(?:kroky|krokov|steps|schritte)\b[^.,;]{0,12}?(\d{1,6})\b',
    ).firstMatch(norm);
    if (m == null) return null;
    final steps = int.tryParse(m.group(1) ?? m.group(2) ?? '');
    if (steps == null || steps <= 0 || !DaylogValidators.isValidSteps(steps)) {
      return null;
    }
    return steps;
  }

  // ---------------------------------------------------------------------------
  // 5. Caffeine drinks with optional count, mg, and time(s)
  // ---------------------------------------------------------------------------
  static const List<(CaffeineDrinkType, List<String>)> _caffeinePatterns = [
    (CaffeineDrinkType.espresso, ['espress', 'preso', 'presso']),
    (
      CaffeineDrinkType.latte,
      ['latte', 'cappuccino', 'kapucino', 'flat white']
    ),
    (CaffeineDrinkType.matcha, ['matcha', 'maca']),
    (
      CaffeineDrinkType.energyDrink,
      [
        'energetak',
        'energy drink',
        'energydrink',
        'redbull',
        'red bull',
        'monster'
      ]
    ),
    (
      CaffeineDrinkType.cola,
      ['kofola', 'coca cola', 'cocacola', 'pepsi', 'cola']
    ),
    (CaffeineDrinkType.tea, ['zeleny caj', 'cierny caj', 'caj', 'tea', 'tee']),
    (
      CaffeineDrinkType.coffee,
      ['kava', 'kavu', 'kavy', 'kavick', 'coffee', 'kaffee']
    ),
  ];

  static List<CaffeineLogItem> _extractCaffeine(
    String norm,
    DateTime now, {
    List<DaylogModuleCaffeineDrink> moduleDrinks = const [],
    String languageCode = 'en',
  }) {
    final items = <CaffeineLogItem>[];
    final defaultTime = CaffeineLogItem.formatTimeOfDay(now);

    // Split into short clauses so times & counts bind to the right drink.
    final clauses = norm.split(RegExp(r'[,;\n]+'));
    for (final clause in clauses) {
      // Match active `.dlmod` custom caffeine drinks first so specific module
      // drinks override generic built-in aliases on the same text span.
      final moduleSpans = <(int, int)>[];
      for (final modDrink in moduleDrinks) {
        final terms = <String>[
          for (final v in modDrink.name.allVariants) normalize(v),
          for (final a in modDrink.aliases) normalize(a),
        ].where((t) => t.length >= 3).toSet();
        for (final term in terms) {
          final regex = RegExp(
            '(?:(\\d+|jeden|jedna|jedno|dva|dve|tri|styri|one|two|three|four|ein|eine|zwei|drei)\\s*(?:x\\s*)?)?\\b${RegExp.escape(term)}\\w*',
          );
          final match = regex.firstMatch(clause);
          if (match == null) continue;
          moduleSpans.add((match.start, match.end));
          final explicitCount = _parseSmallWordNumber(match.group(1));
          final tail = clause.substring(match.end);
          final mgMatch = RegExp(r'^\s*(\d{1,4})\s*mg\b').firstMatch(tail);
          final mg = mgMatch != null
              ? (int.tryParse(mgMatch.group(1)!) ?? modDrink.caffeineMg).clamp(
                  DaylogValidators.minCaffeineMg,
                  DaylogValidators.maxCaffeineMg,
                )
              : modDrink.caffeineMg;
          final times = _extractTimesFromClause(tail);
          final count = math.max(
            1,
            math.min(6, explicitCount ?? (times.isNotEmpty ? times.length : 1)),
          );
          for (var i = 0; i < count; i++) {
            final time = i < times.length
                ? times[i]
                : (times.isNotEmpty ? times.last : defaultTime);
            items.add(
              CaffeineLogItem(
                drinkType: CaffeineDrinkType.custom,
                caffeineMg: mg,
                timeOfDay: time,
                note: modDrink.localizedName(languageCode),
              ),
            );
          }
          break;
        }
      }

      for (final (drinkType, keywords) in _caffeinePatterns) {
        final pattern = keywords.map(RegExp.escape).join('|');
        final regex = RegExp(
          '(?:(\\d+|jeden|jedna|jedno|dva|dve|tri|styri|one|two|three|four|ein|eine|zwei|drei)\\s*(?:x\\s*)?)?\\b(?:$pattern)\\w*',
        );
        final match = regex.firstMatch(clause);
        if (match == null) continue;
        final overlapsModule = moduleSpans.any(
          (s) => match.start < s.$2 && match.end > s.$1,
        );
        if (overlapsModule) continue;

        // Avoid double-matching "kava" when "latte" or "espresso" already matched
        // in the same clause without an explicit coffee mention.
        if (drinkType == CaffeineDrinkType.coffee &&
            items.any((e) =>
                e.drinkType == CaffeineDrinkType.espresso ||
                e.drinkType == CaffeineDrinkType.latte) &&
            !clause.contains('kava') &&
            !clause.contains('kavu') &&
            !clause.contains('coffee') &&
            !clause.contains('kaffee')) {
          continue;
        }

        final explicitCount = _parseSmallWordNumber(match.group(1));

        // Look for custom mg right after the drink (e.g. "kava 120 mg").
        final tail = clause.substring(match.end);
        final mgMatch = RegExp(r'^\s*(\d{1,4})\s*mg\b').firstMatch(tail);
        final mg = mgMatch != null
            ? (int.tryParse(mgMatch.group(1)!) ?? drinkType.defaultMg).clamp(
                DaylogValidators.minCaffeineMg, DaylogValidators.maxCaffeineMg)
            : drinkType.defaultMg;

        // Look for 1 or more times in this clause (e.g. "o 9:00 a 14:30", "at 9 and 15:00")
        final times = _extractTimesFromClause(tail);
        final count = math.max(
          1,
          math.min(6, explicitCount ?? (times.isNotEmpty ? times.length : 1)),
        );

        for (var i = 0; i < count; i++) {
          final time = i < times.length
              ? times[i]
              : (times.isNotEmpty ? times.last : defaultTime);
          items.add(
            CaffeineLogItem(
              drinkType: drinkType,
              caffeineMg: mg,
              timeOfDay: time,
            ),
          );
        }
      }
    }

    items.sort((a, b) => a.timeMinutes.compareTo(b.timeMinutes));
    return items;
  }

  static List<String> _extractTimesFromClause(String segment) {
    final results = <String>[];
    // Matches "o 9:00", "o 14:30", "at 9", "um 15:00", plus chained "a 14:30" / "and 15:00"
    final firstPrefix = RegExp(r'\b(?:o|at|um)\s+').firstMatch(segment);
    if (firstPrefix == null) return results;

    final afterPrefix = segment.substring(firstPrefix.end);
    final timeRegex = RegExp(r'\b(\d{1,2})(?::(\d{2}))?\b');
    for (final m in timeRegex.allMatches(afterPrefix)) {
      // Stop if we ran past another unit (like "30 min" or "200 ml")
      final after = afterPrefix.substring(m.end).trimLeft();
      if (RegExp(r'^(?:min|m\b|h\b|hod|ml|l\b|mg|kg|cm|kcal|krok|step)')
          .hasMatch(after)) {
        continue;
      }
      final h = int.tryParse(m.group(1) ?? '');
      final min = int.tryParse(m.group(2) ?? '0') ?? 0;
      if (h != null && h >= 0 && h <= 23 && min >= 0 && min <= 59) {
        results.add(
          '${h.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}',
        );
      }
    }
    return results;
  }

  // ---------------------------------------------------------------------------
  // 6. Activities
  // ---------------------------------------------------------------------------
  static const List<(ActivityType, List<String>)> _activityKeywords = [
    (
      ActivityType.run,
      [
        'behal',
        'behanie',
        'zabeh',
        'beh',
        'running',
        'jogging',
        'jog',
        'ran',
        'run',
        'laufen',
        'joggen'
      ]
    ),
    (
      ActivityType.walk,
      ['prechadzk', 'chodz', 'kracal', 'walking', 'walked', 'walk', 'spazier']
    ),
    (
      ActivityType.cycle,
      ['bicykl', 'cyklist', 'bajk', 'cycling', 'cycled', 'bike', 'radfahr']
    ),
    (
      ActivityType.strength,
      [
        'posilk',
        'posilnov',
        'silov',
        'cvicil',
        'cvicenie',
        'trening',
        'gym',
        'workout',
        'strength',
        'weights',
        'krafttraining'
      ]
    ),
    (ActivityType.yoga, ['joga', 'jogu', 'yoga']),
    (
      ActivityType.swim,
      ['plavani', 'plaval', 'swimming', 'swam', 'swim', 'schwimm']
    ),
    (
      ActivityType.stretch,
      ['strecing', 'stretching', 'stretch', 'mobilita', 'dehnen']
    ),
    (
      ActivityType.hike,
      ['tura', 'turu', 'turistik', 'hiking', 'hiked', 'hike', 'wandern']
    ),
    (
      ActivityType.sport,
      [
        'futbal',
        'tenis',
        'basketbal',
        'hokej',
        'bedminton',
        'volejbal',
        'sport',
        'football',
        'tennis'
      ]
    ),
    (
      ActivityType.breathing,
      [
        'dychanie',
        'dychove',
        'dychal',
        'dychala',
        'box breathing',
        'breathwork',
        'breathing',
        'atemubung',
        'atmen',
      ]
    ),
  ];

  static List<ActivityItem> _extractActivities(
    String norm,
    double? userWeightKg, {
    List<DaylogModuleSport> moduleSports = const [],
    String languageCode = 'en',
  }) {
    final items = <ActivityItem>[];
    final seenTypes = <ActivityType>{};
    final seenModuleSports = <String>{};
    final clauses = norm.split(RegExp(r'[,;\n]+'));

    for (final clause in clauses) {
      // Check active `.dlmod` sports first so specific module sports take priority
      // over generic built-in keywords.
      var matchedModuleInClause = false;
      for (final modSport in moduleSports) {
        final key = modSport.name.en.toLowerCase();
        if (seenModuleSports.contains(key)) continue;
        final terms = <String>[
          for (final v in modSport.name.allVariants) normalize(v),
          for (final a in modSport.aliases) normalize(a),
        ].where((t) => t.length >= 3).toSet();
        var hit = false;
        for (final term in terms) {
          if (RegExp('\\b${RegExp.escape(term)}\\w*').hasMatch(clause)) {
            hit = true;
            break;
          }
        }
        if (!hit) continue;
        final durationMins = _extractDurationMinutes(clause);
        if (durationMins == null) continue;
        seenModuleSports.add(key);
        matchedModuleInClause = true;
        final intensity = _detectIntensity(clause);
        final kcal = modSport.estimateCalories(
          durationMins,
          intensity: intensity,
          weightKg: userWeightKg,
        );
        items.add(
          ActivityItem(
            type: ActivityType.sport,
            durationMinutes: durationMins,
            intensity: intensity,
            estimatedCalories: kcal,
            note: modSport.localizedName(languageCode),
          ),
        );
      }
      if (matchedModuleInClause) continue;

      for (final (type, keywords) in _activityKeywords) {
        if (seenTypes.contains(type)) continue;
        final pattern = keywords.map(RegExp.escape).join('|');
        final kwMatch = RegExp('\\b(?:$pattern)\\w*').firstMatch(clause);
        if (kwMatch == null) continue;

        // Avoid matching "chodza" inside "vychod" etc. (already bounded by \b).
        // Extract duration in minutes or hours within this clause.
        final durationMins = _extractDurationMinutes(clause);
        if (durationMins == null) continue;

        seenTypes.add(type);
        final intensity = _detectIntensity(clause);
        final kcal = type.estimateCalories(
          durationMins,
          intensity: intensity,
          weightKg: userWeightKg,
        );
        items.add(
          ActivityItem(
            type: type,
            durationMinutes: durationMins,
            intensity: intensity,
            estimatedCalories: kcal,
          ),
        );
      }
    }

    return items;
  }

  static int? _extractDurationMinutes(String clause) {
    // "1h 20m"
    final hm = RegExp(
      r'\b(\d{1,2})\s*(?:h|hod\w*|hour\w*|hr\w*|std)\s*(\d{1,2})\s*(?:m|min\w*)\b',
    ).firstMatch(clause);
    if (hm != null) {
      final h = int.tryParse(hm.group(1) ?? '') ?? 0;
      final m = int.tryParse(hm.group(2) ?? '') ?? 0;
      final total = h * 60 + m;
      if (total >= DaylogValidators.minActivityMinutes &&
          total <= DaylogValidators.maxActivityMinutes) {
        return total;
      }
    }

    // "35 min" / "45 minut"
    final mins = RegExp(r'\b(\d{1,3})\s*(?:min\w*|m)\b').firstMatch(clause);
    if (mins != null) {
      final m = int.tryParse(mins.group(1) ?? '');
      if (m != null &&
          m >= DaylogValidators.minActivityMinutes &&
          m <= DaylogValidators.maxActivityMinutes) {
        return m;
      }
    }

    // "1.5h" / "1 hodinu" (only if not sleep)
    if (!RegExp(r'\b(?:spal\w*|spanok|slept|sleep|geschlafen)\b')
        .hasMatch(clause)) {
      final hrs = RegExp(
              r'\b(\d+(?:\.\d+)?)\s*(?:h|hod\w*|hour\w*|hr\w*|std|stund\w*)\b')
          .firstMatch(clause);
      if (hrs != null) {
        final h = double.tryParse(hrs.group(1) ?? '');
        if (h != null && h > 0 && h <= 12) {
          return (h * 60).round();
        }
      }
    }

    return null;
  }

  static ActivityIntensity? _detectIntensity(String clause) {
    if (RegExp(r'\b(?:lahk\w*|pomaly|jemn\w*|light|easy|leicht\w*)\b')
        .hasMatch(clause)) {
      return ActivityIntensity.light;
    }
    if (RegExp(
            r'\b(?:tazk\w*|intenziv\w*|rychl\w*|hard|vigorous|intense|hart\w*|intensiv\w*)\b')
        .hasMatch(clause)) {
      return ActivityIntensity.vigorous;
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // 7. Food & Snacks (matched against the user's offline FoodCatalog + aliases)
  // ---------------------------------------------------------------------------
  static const Map<String, List<String>> _foodAliasesByCanonicalLower = {
    'apple': ['jablko', 'jablka', 'jablk', 'apfel', 'apfeln'],
    'banana': ['banan', 'banany', 'banane', 'bananen'],
    'orange': ['pomaranc', 'orange', 'orangen'],
    'mixed berries': [
      'bobule',
      'cucoriedk',
      'maliny',
      'jahody',
      'beeren',
      'berries'
    ],
    'oatmeal': [
      'ovsene vlocky',
      'ovsena kasa',
      'kasa',
      'haferflocken',
      'porridge'
    ],
    'scrambled eggs': [
      'prazenic',
      'vajick',
      'vajce',
      'vajcia',
      'ruhrei',
      'eggs'
    ],
    'bread slice': ['chlieb', 'chleba', 'pecivo', 'rozok', 'brot'],
    'sandwich': ['sendvic', 'baget', 'toast', 'tost', 'sandwich'],
    'chicken & rice': [
      'kuracie s ryzou',
      'kura s ryzou',
      'ryza s kuratom',
      'hahnchen mit reis'
    ],
    'pasta dish': ['cestovin', 'spagety', 'pasta', 'nudeln'],
    'salad bowl': ['salat', 'salad'],
    'pizza slice': ['pizza', 'pizzu', 'pizze'],
    'plain yogurt': ['jogurt', 'joghurt', 'yogurt'],
    'mixed nuts': ['orech', 'oriesk', 'mandle', 'nusse', 'nuts'],
    'granola bar': [
      'musli tycink',
      'proteinova tycink',
      'tycink',
      'musliriegel'
    ],
    'potato chips': ['cipsy', 'chipsy', 'chips'],
    'cookie': ['susienk', 'keks', 'kolacik', 'cookie', 'keks'],
    'dark chocolate': [
      'horka cokolad',
      'tmava cokolad',
      'cokolad',
      'schokolade',
      'chocolate'
    ],
    'milk chocolate': ['mliecna cokolad', 'vollmilchschokolade'],
    'ice cream scoop': ['zmrzlin', 'eis', 'ice cream'],
    'orange juice': ['pomarancovy dzus', 'dzus', 'orangensaft', 'juice'],
    'smoothie': ['smoothie'],
  };

  static List<FoodLogItem> _extractFoods(
    String norm,
    List<FoodCatalogItem> catalog, {
    List<DaylogModuleFood> moduleFoods = const [],
    String languageCode = 'en',
  }) {
    final results = <FoodLogItem>[];
    final matchedCatalogIds = <int>{};
    final matchedNamesLower = <String>{};

    final modAliasesByLower = <String, List<String>>{};
    for (final mf in moduleFoods) {
      final allTerms = [
        for (final v in mf.name.allVariants) normalize(v),
        for (final a in mf.aliases) normalize(a),
      ];
      for (final v in mf.name.allVariants) {
        modAliasesByLower[normalize(v)] = allTerms;
      }
    }

    for (final item in catalog) {
      if (item.isArchived) continue;
      final canonicalLower = normalize(item.name);
      // Skip "Coffee with milk" so caffeine parser handles coffee cleanly
      if (canonicalLower == 'coffee with milk') continue;

      final terms = <String>{
        canonicalLower,
        ...?_foodAliasesByCanonicalLower[canonicalLower],
        ...?modAliasesByLower[canonicalLower],
      };

      for (final term in terms) {
        if (term.length < 3) continue;
        final regex = RegExp(
          '(?:(\\d+(?:\\.\\d+)?|jeden|jedna|jedno|dva|dve|tri|styri|one|two|three|four|ein|eine|zwei|drei)\\s*(?:x\\s*)?)?\\b${RegExp.escape(term)}\\w*',
        );
        final m = regex.firstMatch(norm);
        if (m == null) continue;
        if (!matchedCatalogIds.add(item.id)) break;
        matchedNamesLower.add(canonicalLower);

        final rawCount = m.group(1);
        final servings = _parseServingsToken(rawCount) ?? 1.0;
        results.add(FoodLogItem.fromCatalog(item, servings: servings));
        break;
      }
    }

    // Match module foods not already present in the DB catalog.
    for (final mf in moduleFoods) {
      final variantNorms = [
        for (final v in mf.name.allVariants) normalize(v),
      ];
      if (variantNorms.any(matchedNamesLower.contains)) continue;
      final terms = <String>{
        ...variantNorms,
        for (final a in mf.aliases) normalize(a),
      };
      for (final term in terms) {
        if (term.length < 3) continue;
        final regex = RegExp(
          '(?:(\\d+(?:\\.\\d+)?|jeden|jedna|jedno|dva|dve|tri|styri|one|two|three|four|ein|eine|zwei|drei)\\s*(?:x\\s*)?)?\\b${RegExp.escape(term)}\\w*',
        );
        final m = regex.firstMatch(norm);
        if (m == null) continue;
        matchedNamesLower.addAll(variantNorms);
        final servings = _parseServingsToken(m.group(1)) ?? 1.0;
        final total = (mf.caloriesPerServing * servings).round();
        results.add(
          FoodLogItem(
            foodName: mf.localizedName(languageCode),
            servingLabel: mf.localizedServingLabel(languageCode),
            servings: servings,
            caloriesPerServing: mf.caloriesPerServing,
            totalCalories: total,
          ),
        );
        break;
      }
    }

    return results;
  }

  static double? _parseServingsToken(String? token) {
    if (token == null) return null;
    final direct = double.tryParse(token);
    if (direct != null && DaylogValidators.isValidServings(direct)) {
      return direct;
    }
    final word = _parseSmallWordNumber(token);
    return word?.toDouble();
  }

  // ---------------------------------------------------------------------------
  // 8. Day tags / physical & mental feelings
  // ---------------------------------------------------------------------------
  static const List<(BuiltInDayTag, List<String>)> _dayTagPatterns = [
    (
      BuiltInDayTag.headache,
      [
        'boli ma hlava',
        'bolest hlavy',
        'bolesti hlavy',
        'migren',
        'headache',
        'migraine',
        'kopfschmerz'
      ]
    ),
    (
      BuiltInDayTag.fatigue,
      [
        'unaven',
        'unava',
        'vycerpan',
        'ospal',
        'tired',
        'fatigue',
        'exhausted',
        'mude',
        'mudigkeit'
      ]
    ),
    (
      BuiltInDayTag.soreness,
      [
        'svalovk',
        'svalovic',
        'bolia ma svaly',
        'soreness',
        'sore muscles',
        'muskelkater'
      ]
    ),
    (
      BuiltInDayTag.illness,
      [
        'prechladn',
        'chory',
        'chora',
        'nadch',
        'horuck',
        'kasel',
        'sick',
        'illness',
        'fever',
        'erkalt',
        'krank'
      ]
    ),
    (
      BuiltInDayTag.digestion,
      [
        'boli ma brucho',
        'zaludok',
        'traveni',
        'stomach',
        'digestion',
        'bauchschmerz',
        'verdauung'
      ]
    ),
    (
      BuiltInDayTag.stressed,
      ['stres', 'stress', 'nervozn', 'stressed', 'gestresst']
    ),
    (
      BuiltInDayTag.focused,
      [
        'fokus',
        'sustreden',
        'produktivn',
        'focused',
        'deep work',
        'productive',
        'konzentriert'
      ]
    ),
    (
      BuiltInDayTag.energized,
      [
        'vela energie',
        'plny energie',
        'plna energie',
        'energized',
        'high energy',
        'viel energie'
      ]
    ),
    (
      BuiltInDayTag.calm,
      [
        'pokojny',
        'pokojna',
        'kludny',
        'kludna',
        'uvolnen',
        'calm',
        'relaxed',
        'ruhig',
        'entspannt'
      ]
    ),
    (
      BuiltInDayTag.social,
      [
        's priatelmi',
        's kamosmi',
        'spolocnost',
        's rodinou',
        'with friends',
        'social',
        'mit freunden'
      ]
    ),
    (
      BuiltInDayTag.travel,
      ['cestuj', 'cestovani', 'na ceste', 'vylet', 'travel', 'flying', 'reisen']
    ),
    (
      BuiltInDayTag.outdoors,
      ['vonku', 'v prirode', 'na vzduchu', 'outdoors', 'outside', 'draussen']
    ),
  ];

  static List<String> _extractDayTags(
    String norm, {
    List<DaylogModuleDayTag> moduleTags = const [],
    String languageCode = 'en',
  }) {
    final tags = <String>[];
    for (final (tag, keywords) in _dayTagPatterns) {
      for (final kw in keywords) {
        if (RegExp('\\b${RegExp.escape(kw)}').hasMatch(norm)) {
          tags.add(tag.key);
          break;
        }
      }
    }
    for (final modTag in moduleTags) {
      final terms = <String>[
        for (final v in modTag.name.allVariants) normalize(v),
        for (final a in modTag.aliases) normalize(a),
      ].where((t) => t.length >= 3).toSet();
      for (final kw in terms) {
        if (RegExp('\\b${RegExp.escape(kw)}').hasMatch(norm)) {
          tags.add(modTag.localizedName(languageCode));
          break;
        }
      }
    }
    return DayTagCodec.normalizeList(tags);
  }

  // ---------------------------------------------------------------------------
  // 9. Book reading progress (matches active books)
  // ---------------------------------------------------------------------------
  static List<BookReadingLogItem> _extractReading(
    String norm,
    List<BookItem> activeBooks,
  ) {
    if (activeBooks.isEmpty) return const [];
    final m = RegExp(
      r'(?:stran\w*|page|p\.|seite)\s*(\d{1,5})\b|'
      r'\b(?:precital\w*|cital\w*|read|gelesen)\b[^.,;]{0,20}?(\d{1,5})\s*(?:stran\w*|page\w*|seite\w*)?\b',
    ).firstMatch(norm);
    if (m == null) return const [];

    final page = int.tryParse(m.group(1) ?? m.group(2) ?? '');
    if (page == null || page <= 0) return const [];

    // Try to match a book by title first; otherwise fall back to first active book.
    BookItem target = activeBooks.first;
    for (final book in activeBooks) {
      final normTitle = normalize(book.title);
      if (normTitle.length >= 3 && norm.contains(normTitle)) {
        target = book;
        break;
      }
    }

    final clamped = page.clamp(1, target.totalPages);
    return [
      BookReadingLogItem(
        bookId: target.id,
        bookTitle: target.title,
        totalPages: target.totalPages,
        pageNumber: clamped,
      ),
    ];
  }

  // ---------------------------------------------------------------------------
  // 10. Heart Rate / Pulse (BPM)
  // ---------------------------------------------------------------------------
  static int? _extractPulseBpm(String norm) {
    // Pattern A: explicit "68 bpm" / "72bpm"
    final bpmUnit = RegExp(r'\b(\d{2,3})\s*bpm\b').firstMatch(norm);
    if (bpmUnit != null) {
      final bpm = int.tryParse(bpmUnit.group(1) ?? '');
      if (bpm != null && DaylogValidators.isValidPulseBpm(bpm)) {
        return bpm;
      }
    }

    // Pattern B: "tep 68" / "pulz 72" / "heart rate 66" / "puls 64" / "hr 62"
    final ctxMatch = RegExp(
      r'\b(?:srdcov\w*\s+tep|tep\w*|pulz\w*|pulse|puls|heart\s*rate|hearth\s*(?:rate|beat)|heartbeat|herzfrequenz|hr)\b[^.,;]{0,16}?(\d{2,3})\b',
    ).firstMatch(norm);
    if (ctxMatch != null) {
      final bpm = int.tryParse(ctxMatch.group(1) ?? '');
      if (bpm != null && DaylogValidators.isValidPulseBpm(bpm)) {
        return bpm;
      }
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // 11. Screen Time (minutes)
  // ---------------------------------------------------------------------------
  static int? _extractScreenTimeMinutes(String norm) {
    // Pattern A: "screen time 3h 20m" / "na mobile 2h 15m" / "bildschirmzeit 1h 45m"
    final hmMatch = RegExp(
      r'\b(?:screen\s*time|screentime|cas\s*pred\s*obrazovk\w*|obrazovk\w*|na\s*mobile|mobil\w*|phone\s*(?:time|usage)?|bildschirmzeit|handy)\b[^.,;]{0,20}?(\d{1,2})\s*(?:h|hod\w*|hour\w*|hr\w*|std|stund\w*)\s*(?:a\s+|and\s+|und\s+)?(\d{1,2})\s*(?:m|min\w*)\b|'
      r'\b(\d{1,2})\s*(?:h|hod\w*|hour\w*|hr\w*|std|stund\w*)\s*(\d{1,2})\s*(?:m|min\w*)\b[^.,;]{0,16}?(?:screen\s*time|screentime|obrazovk\w*|na\s*mobile|bildschirmzeit)\b',
    ).firstMatch(norm);
    if (hmMatch != null) {
      final h = int.tryParse(hmMatch.group(1) ?? hmMatch.group(3) ?? '');
      final m = int.tryParse(hmMatch.group(2) ?? hmMatch.group(4) ?? '');
      if (h != null && m != null) {
        final total = h * 60 + m;
        if (total > 0 && DaylogValidators.isValidScreenTimeMinutes(total)) {
          return total;
        }
      }
    }

    // Pattern B: "screen time 3.5h" / "na mobile 4 hod" / "bildschirmzeit 2,5 std"
    final decMatch = RegExp(
      r'\b(?:screen\s*time|screentime|cas\s*pred\s*obrazovk\w*|obrazovk\w*|na\s*mobile|phone\s*(?:time|usage)|bildschirmzeit|handy)\b[^.,;]{0,20}?(\d+(?:\.\d+)?)\s*(?:h|hod\w*|hour\w*|hr\w*|std|stund\w*)\b|'
      r'\b(\d+(?:\.\d+)?)\s*(?:h|hod\w*|hour\w*|hr\w*|std|stund\w*)\b[^.,;]{0,16}?(?:screen\s*time|screentime|obrazovk\w*|na\s*mobile|bildschirmzeit)\b',
    ).firstMatch(norm);
    if (decMatch != null) {
      final hours =
          double.tryParse(decMatch.group(1) ?? decMatch.group(2) ?? '');
      if (hours != null && hours > 0 && hours <= 24) {
        final total = (hours * 60).round();
        if (total > 0 && DaylogValidators.isValidScreenTimeMinutes(total)) {
          return total;
        }
      }
    }

    // Pattern C: "screen time 90 min" / "obrazovka 120 min"
    final minMatch = RegExp(
      r'\b(?:screen\s*time|screentime|cas\s*pred\s*obrazovk\w*|obrazovk\w*|na\s*mobile|bildschirmzeit)\b[^.,;]{0,20}?(\d{1,4})\s*(?:m|min\w*)\b',
    ).firstMatch(norm);
    if (minMatch != null) {
      final mins = int.tryParse(minMatch.group(1) ?? '');
      if (mins != null &&
          mins > 0 &&
          DaylogValidators.isValidScreenTimeMinutes(mins)) {
        return mins;
      }
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // 12. Daily Habits (matches active habits + starter aliases)
  // ---------------------------------------------------------------------------
  static final Map<String, RegExp> _starterHabitAliases = {
    'stretch': RegExp(
      r'\b(?:stretching|strecing|rozcvi\w*|natiah\w*|morning stretch|dehnen)\b',
    ),
    'walk': RegExp(
      r'\b(?:cas vonku|time outdoors|draussen gewesen)\b',
    ),
    'book': RegExp(
      r'\b(?:read a few pages|cital\w*\s+knih\w*|precital\w*\s+par\s+stran|buch gelesen)\b',
    ),
    'mindful': RegExp(
      r'\b(?:meditac\w*|meditov\w*|mindful\w*|dychani\w*|achtsam\w*)\b',
    ),
    'moon': RegExp(
      r'\b(?:bez mobilu|bez obrazovk\w*|screen[\s-]*free|ohne handy)\b',
    ),
  };

  static List<HabitDefinition> _extractCompletedHabits(
    String norm,
    List<HabitDefinition> activeHabits,
  ) {
    if (activeHabits.isEmpty) return const [];
    final matched = <HabitDefinition>[];
    final seenIds = <int>{};

    for (final habit in activeHabits) {
      if (habit.isArchived || seenIds.contains(habit.id)) continue;
      final normName = normalize(habit.name);
      var hit = false;
      if (normName.length >= 4 &&
          RegExp('\\b${RegExp.escape(normName)}\\b').hasMatch(norm)) {
        hit = true;
      }
      if (!hit) {
        final alias = _starterHabitAliases[habit.iconKey];
        if (alias != null && alias.hasMatch(norm)) {
          hit = true;
        }
      }
      if (hit) {
        seenIds.add(habit.id);
        matched.add(habit);
      }
    }
    return matched;
  }

  // ---------------------------------------------------------------------------
  // 13. Scheduled Medications (matches active medications)
  // ---------------------------------------------------------------------------
  static List<MedicationLogItem> _extractMedicationLogs(
    String norm,
    List<MedicationItem> activeMedications,
    Set<String> alreadyTakenSlots,
    DateTime clock,
  ) {
    if (activeMedications.isEmpty) return const [];
    final matched = <MedicationLogItem>[];

    for (final med in activeMedications) {
      if (med.isArchived) continue;
      final normName = normalize(med.name);
      if (normName.length < 3) continue;

      final match = RegExp('\\b${RegExp.escape(normName)}\\b').firstMatch(norm);
      if (match == null) continue;

      // Guard against simple negation right before the medication name.
      final prefixStart = math.max(0, match.start - 22);
      final prefix = norm.substring(prefixStart, match.start);
      if (RegExp(
        r'\b(?:nezobral\w*|nevzal\w*|nedal\w*|zabudol|forgot|didnt take|didn t take|nicht genommen|vergessen)\b',
      ).hasMatch(prefix)) {
        continue;
      }

      final slots = med.scheduleTimes;
      if (slots.isEmpty) continue;
      String chosenSlot = slots.first;
      for (final slot in slots) {
        if (!alreadyTakenSlots.contains('${med.id}@$slot')) {
          chosenSlot = slot;
          break;
        }
      }

      matched.add(
        MedicationLogItem(
          medicationId: med.id,
          medicationName: med.name,
          dosage: med.dosage,
          scheduledTime: chosenSlot,
          takenAt: clock,
        ),
      );
    }
    return matched;
  }

  static int? _parseSmallWordNumber(String? token) {
    if (token == null) return null;
    final direct = int.tryParse(token);
    if (direct != null && direct > 0) return direct;
    return switch (token) {
      'jeden' || 'jedna' || 'jedno' || 'one' || 'ein' || 'eine' => 1,
      'dva' || 'dve' || 'two' || 'zwei' => 2,
      'tri' || 'three' || 'drei' => 3,
      'styri' || 'four' || 'vier' => 4,
      'pat' || 'five' || 'funf' => 5,
      _ => null,
    };
  }
}
