import '../../shared/models/user_preferences.dart';
import 'unit_converter.dart';

/// Input validation rules shared by UI forms, repository writes, and JSON import.
abstract final class DaylogValidators {
  static const double minWeightKg = 10.0;
  static const double maxWeightKg = 500.0;

  static const double minHeightCm = 50.0;
  static const double maxHeightCm = 280.0;

  static const int minSleepMinutes = 1;
  static const int maxSleepMinutes = 24 * 60;

  static const int minHydrationMl = 0;
  static const int maxHydrationMl = 15000;

  static const int minSteps = 0;
  static const int maxSteps = 250000;

  static const int minScreenTimeMinutes = 0;
  static const int maxScreenTimeMinutes = 24 * 60;

  static const int minActivityMinutes = 1;
  static const int maxActivityMinutes = 24 * 60;

  static const int maxNotesLength = 5000;
  static const int maxHabitNameLength = 48;

  static const int maxFoodNameLength = 80;
  static const int maxServingLabelLength = 48;
  static const int maxCaloriesPerServing = 5000;
  static const int maxActivityCalories = 10000;
  static const double minServings = 0.1;
  static const double maxServings = 50.0;

  static const int maxBookTitleLength = 100;
  static const int minBookPages = 1;
  static const int maxBookPages = 50000;

  static const int minCaffeineMg = 1;
  static const int maxCaffeineMg = 1500;

  static const int minPulseBpm = 35;
  static const int maxPulseBpm = 220;

  static String? validateWeightInput(String? raw, WeightUnit unit) {
    if (raw == null || raw.trim().isEmpty) return null; // Optional field
    final normalized = raw.trim().replaceAll(',', '.');
    final parsed = double.tryParse(normalized);
    if (parsed == null) return 'Enter a valid number';
    final kg = UnitConverter.weightToKg(parsed, unit);
    if (kg < minWeightKg || kg > maxWeightKg) {
      final minDisplay =
          UnitConverter.weightFromKg(minWeightKg, unit).toStringAsFixed(0);
      final maxDisplay =
          UnitConverter.weightFromKg(maxWeightKg, unit).toStringAsFixed(0);
      return 'Enter between $minDisplay and $maxDisplay ${unit.symbol}';
    }
    return null;
  }

  static String? validateHeightCmInput(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null; // Optional field
    final normalized = raw.trim().replaceAll(',', '.');
    final parsed = double.tryParse(normalized);
    if (parsed == null) return 'Enter a valid number';
    if (parsed < minHeightCm || parsed > maxHeightCm) {
      return 'Enter between ${minHeightCm.toInt()} and ${maxHeightCm.toInt()} cm';
    }
    return null;
  }

  static String? validateHeightFeetInchesInput(
    String? feetRaw,
    String? inchesRaw,
  ) {
    final feetEmpty = feetRaw == null || feetRaw.trim().isEmpty;
    final inchesEmpty = inchesRaw == null || inchesRaw.trim().isEmpty;
    if (feetEmpty && inchesEmpty) return null; // Optional field

    final feet = int.tryParse((feetRaw ?? '').trim());
    final inches = inchesEmpty
        ? 0.0
        : double.tryParse(inchesRaw.trim().replaceAll(',', '.'));
    if (feet == null || inches == null) {
      return 'Enter valid feet and inches';
    }
    if (inches < 0 || inches >= 12) {
      return 'Inches must be between 0 and 11.9';
    }
    final cm = UnitConverter.feetInchesToCm(feet, inches);
    if (cm < minHeightCm || cm > maxHeightCm) {
      return 'Height must be between 1\'8" and 9\'2"';
    }
    return null;
  }

  static String? validateHydrationInput(String? raw, HydrationUnit unit) {
    if (raw == null || raw.trim().isEmpty) return null; // Optional field
    final normalized = raw.trim().replaceAll(',', '.');
    final parsed = double.tryParse(normalized);
    if (parsed == null) return 'Enter a valid number';
    if (parsed < 0) return 'Value cannot be negative';
    final ml = UnitConverter.hydrationToMl(parsed, unit);
    if (ml > maxHydrationMl) {
      final maxDisplay = UnitConverter.hydrationFromMl(maxHydrationMl, unit)
          .toStringAsFixed(0);
      return 'Must be $maxDisplay ${unit.symbol} or less';
    }
    return null;
  }

  static String? validateSleepMinutes(int? minutes) {
    if (minutes == null) return null;
    if (minutes < minSleepMinutes || minutes > maxSleepMinutes) {
      return 'Sleep duration must be between 1 minute and 24 hours';
    }
    return null;
  }

  static String? validateActivityDuration(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return 'Enter duration in minutes';
    }
    final parsed = int.tryParse(raw.trim());
    if (parsed == null) return 'Enter a whole number';
    if (parsed < minActivityMinutes || parsed > maxActivityMinutes) {
      return 'Enter between $minActivityMinutes and $maxActivityMinutes min';
    }
    return null;
  }

  static String? validateHabitName(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return 'Enter a habit name';
    if (trimmed.length > maxHabitNameLength) {
      return 'Keep under $maxHabitNameLength characters';
    }
    return null;
  }

  static String? validateNotes(String? raw) {
    if (raw == null) return null;
    if (raw.length > maxNotesLength) {
      return 'Notes must be under $maxNotesLength characters';
    }
    return null;
  }

  static String? validateFoodName(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return 'Enter a food or snack name';
    if (trimmed.length > maxFoodNameLength) {
      return 'Keep under $maxFoodNameLength characters';
    }
    return null;
  }

  static String? validateServingLabel(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return 'Enter a serving description (e.g. 1 bar)';
    if (trimmed.length > maxServingLabelLength) {
      return 'Keep under $maxServingLabelLength characters';
    }
    return null;
  }

  static String? validateCaloriesPerServing(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return 'Enter approximate kcal per serving';
    }
    final parsed = int.tryParse(raw.trim());
    if (parsed == null) return 'Enter a whole number';
    if (parsed < 0 || parsed > maxCaloriesPerServing) {
      return 'Enter between 0 and $maxCaloriesPerServing kcal';
    }
    return null;
  }

  static String? validateServingsInput(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return 'Enter number of servings';
    }
    final parsed = double.tryParse(raw.trim().replaceAll(',', '.'));
    if (parsed == null) return 'Enter a valid number';
    if (parsed < minServings || parsed > maxServings) {
      return 'Enter between $minServings and ${maxServings.toInt()}';
    }
    return null;
  }

  static String? validateOptionalActivityCalories(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null; // Uses auto-estimate
    final parsed = int.tryParse(raw.trim());
    if (parsed == null) return 'Enter a whole number';
    if (parsed < 0 || parsed > maxActivityCalories) {
      return 'Enter between 0 and $maxActivityCalories kcal';
    }
    return null;
  }

  static bool isValidActivityCalories(int? kcal) =>
      kcal == null || (kcal >= 0 && kcal <= maxActivityCalories);

  static bool isValidServings(double servings) =>
      servings >= minServings && servings <= maxServings;

  static bool isValidCaloriesPerServing(int kcal) =>
      kcal >= 0 && kcal <= maxCaloriesPerServing;

  static bool isValidWeightKg(double? kg) =>
      kg == null || (kg >= minWeightKg && kg <= maxWeightKg);

  static bool isValidHeightCm(double? cm) =>
      cm == null || (cm >= minHeightCm && cm <= maxHeightCm);

  static bool isValidSleepMinutes(int? minutes) =>
      minutes == null ||
      (minutes >= minSleepMinutes && minutes <= maxSleepMinutes);

  static bool isValidScore(int? score) =>
      score == null || (score >= 1 && score <= 5);

  static bool isValidHydrationMl(int? ml) =>
      ml == null || (ml >= minHydrationMl && ml <= maxHydrationMl);

  static bool isValidSteps(int? steps) =>
      steps == null || (steps >= minSteps && steps <= maxSteps);

  static bool isValidScreenTimeMinutes(int? minutes) =>
      minutes == null ||
      (minutes >= minScreenTimeMinutes && minutes <= maxScreenTimeMinutes);

  static bool isValidPulseBpm(int? bpm) =>
      bpm == null || (bpm >= minPulseBpm && bpm <= maxPulseBpm);

  static String? validateBookTitle(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return 'Enter a book title';
    if (trimmed.length > maxBookTitleLength) {
      return 'Keep under $maxBookTitleLength characters';
    }
    return null;
  }

  static String? validateBookTotalPages(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return 'Enter total pages';
    }
    final parsed = int.tryParse(raw.trim());
    if (parsed == null) return 'Enter a whole number';
    if (parsed < minBookPages || parsed > maxBookPages) {
      return 'Enter between $minBookPages and $maxBookPages pages';
    }
    return null;
  }

  static String? validateBookPageNumber(String? raw, int totalPages) {
    if (raw == null || raw.trim().isEmpty) {
      return 'Enter current page';
    }
    final parsed = int.tryParse(raw.trim());
    if (parsed == null) return 'Enter a whole number';
    if (parsed < 0 || parsed > totalPages) {
      return 'Enter between 0 and $totalPages';
    }
    return null;
  }

  static bool isValidBookTotalPages(int pages) =>
      pages >= minBookPages && pages <= maxBookPages;

  static bool isValidBookPageNumber(int page, int totalPages) =>
      page >= 0 && page <= totalPages;

  static bool isValidCaffeineMg(int mg) =>
      mg >= minCaffeineMg && mg <= maxCaffeineMg;

  static String? validateCaffeineMgInput(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'Enter approx. caffeine (mg)';
    final parsed = int.tryParse(raw.trim());
    if (parsed == null) return 'Enter a whole number';
    if (!isValidCaffeineMg(parsed)) {
      return 'Enter between $minCaffeineMg and $maxCaffeineMg mg';
    }
    return null;
  }

  static bool isValidTimeOfDay(String raw) {
    if (raw.length != 5 || raw[2] != ':') return false;
    final h = int.tryParse(raw.substring(0, 2));
    final m = int.tryParse(raw.substring(3, 5));
    return h != null && m != null && h >= 0 && h <= 23 && m >= 0 && m <= 59;
  }
}
