import '../../shared/models/user_preferences.dart';

/// Pure unit conversion and formatting utilities.
///
/// The database always stores canonical metric units:
/// - Weight in kilograms (`kg`)
/// - Height in centimeters (`cm`)
/// - Hydration in milliliters (`ml`)
/// - Durations in minutes (`min`)
abstract final class UnitConverter {
  static const double _lbsPerKg = 2.2046226218;
  static const double _cmPerInch = 2.54;
  static const double _mlPerFlOz = 29.5735295625;

  // Weight
  static double kgToLb(double kg) => kg * _lbsPerKg;
  static double lbToKg(double lb) => lb / _lbsPerKg;

  static double weightFromKg(double kg, WeightUnit unit) {
    return switch (unit) {
      WeightUnit.kg => kg,
      WeightUnit.lb => kgToLb(kg),
    };
  }

  static double weightToKg(double value, WeightUnit unit) {
    return switch (unit) {
      WeightUnit.kg => value,
      WeightUnit.lb => lbToKg(value),
    };
  }

  static String formatWeight(double kg, WeightUnit unit) {
    final value = weightFromKg(kg, unit);
    final formatted = value.toStringAsFixed(1);
    return '$formatted ${unit.symbol}';
  }

  // Height
  static ({int feet, double inches}) cmToFeetInches(double cm) {
    final totalInches = cm / _cmPerInch;
    var feet = totalInches ~/ 12;
    var inches = totalInches - (feet * 12);
    if (inches >= 11.95) {
      feet += 1;
      inches = 0;
    }
    return (feet: feet, inches: double.parse(inches.toStringAsFixed(1)));
  }

  static double feetInchesToCm(int feet, double inches) {
    return ((feet * 12) + inches) * _cmPerInch;
  }

  static String formatHeight(double cm, HeightUnit unit) {
    return switch (unit) {
      HeightUnit.cm => '${cm.toStringAsFixed(cm % 1 == 0 ? 0 : 1)} cm',
      HeightUnit.ftIn => () {
          final fi = cmToFeetInches(cm);
          final inStr = fi.inches % 1 == 0
              ? fi.inches.toInt().toString()
              : fi.inches.toStringAsFixed(1);
          return "${fi.feet}' $inStr\"";
        }(),
    };
  }

  // Hydration
  static double mlToFlOz(int ml) => ml / _mlPerFlOz;
  static int flOzToMl(double oz) => (oz * _mlPerFlOz).round();

  static double hydrationFromMl(int ml, HydrationUnit unit) {
    return switch (unit) {
      HydrationUnit.ml => ml.toDouble(),
      HydrationUnit.flOz => mlToFlOz(ml),
    };
  }

  static int hydrationToMl(double value, HydrationUnit unit) {
    return switch (unit) {
      HydrationUnit.ml => value.round(),
      HydrationUnit.flOz => flOzToMl(value),
    };
  }

  static String formatHydration(int ml, HydrationUnit unit) {
    return switch (unit) {
      HydrationUnit.ml => ml >= 1000
          ? '${(ml / 1000).toStringAsFixed(ml % 100 == 0 ? 1 : 2)} L'
          : '$ml ml',
      HydrationUnit.flOz => '${mlToFlOz(ml).toStringAsFixed(1)} fl oz',
    };
  }

  static String formatHydrationExact(int ml, HydrationUnit unit) {
    return switch (unit) {
      HydrationUnit.ml => '$ml ml',
      HydrationUnit.flOz => '${mlToFlOz(ml).toStringAsFixed(1)} fl oz',
    };
  }

  /// Suggested quick-add increment in canonical milliliters for the chosen unit.
  static int quickHydrationStepMl(HydrationUnit unit) {
    return switch (unit) {
      HydrationUnit.ml => 250,
      HydrationUnit.flOz => flOzToMl(8), // 8 fl oz (~237 ml)
    };
  }

  static String quickHydrationStepLabel(HydrationUnit unit) {
    return switch (unit) {
      HydrationUnit.ml => '+250 ml',
      HydrationUnit.flOz => '+8 fl oz',
    };
  }

  // Durations
  static String formatSleepDuration(int minutes) {
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (hours == 0) return '${mins}m';
    if (mins == 0) return '${hours}h';
    return '${hours}h ${mins}m';
  }

  static String formatActivityDuration(int minutes) {
    if (minutes < 60) return '$minutes min';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (mins == 0) return '${hours}h';
    return '${hours}h ${mins}m';
  }

  // Steps & rough walking distance (strictly approximate)
  static const double _kmPerMile = 1.609344;

  /// Rough walking distance in kilometers estimated from step count and
  /// optional height (defaults to ~0.75 m stride when height is unavailable).
  static double estimateStepDistanceKm(int steps, {double? heightCm}) {
    if (steps <= 0) return 0;
    final strideMeters =
        (heightCm != null && heightCm > 0) ? (heightCm * 0.414 / 100.0) : 0.75;
    return (steps * strideMeters) / 1000.0;
  }

  static String formatStepDistance(
    int steps,
    HeightUnit unit, {
    double? heightCm,
  }) {
    final km = estimateStepDistanceKm(steps, heightCm: heightCm);
    return switch (unit) {
      HeightUnit.cm => '${km.toStringAsFixed(km >= 10 ? 1 : 2)} km',
      HeightUnit.ftIn => () {
          final miles = km / _kmPerMile;
          return '${miles.toStringAsFixed(miles >= 10 ? 1 : 2)} mi';
        }(),
    };
  }

  /// Formats an integer step count with clean thin-space thousands grouping.
  static String formatStepsCount(int steps) {
    final s = steps.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final remaining = s.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buf.write('\u2009');
      }
      buf.write(s[i]);
    }
    return steps < 0 ? '-${buf.toString()}' : buf.toString();
  }

  /// Pure mathematical Body Mass Index (`weightKg / (heightMeters^2)`).
  ///
  /// Returns `null` when either weight or height is missing or non-positive.
  /// Strictly informational — never medical advice or a diagnostic measure.
  static double? calculateBmi({
    required double? weightKg,
    required double? heightCm,
  }) {
    if (weightKg == null || heightCm == null) return null;
    if (weightKg <= 0 || heightCm <= 0) return null;
    final heightM = heightCm / 100.0;
    return weightKg / (heightM * heightM);
  }

  static String formatBmi(double bmi) => bmi.toStringAsFixed(1);

  /// Standard WHO reference BMI category for adults only (rough reference,
  /// never exact and never medical advice).
  static AdultBmiCategory adultBmiCategory(double bmi) {
    final rounded = double.parse(bmi.toStringAsFixed(1));
    if (rounded < 18.5) return AdultBmiCategory.underweight;
    if (rounded < 25.0) return AdultBmiCategory.normal;
    if (rounded < 30.0) return AdultBmiCategory.overweight;
    if (rounded < 35.0) return AdultBmiCategory.obesity1;
    if (rounded < 40.0) return AdultBmiCategory.obesity2;
    return AdultBmiCategory.obesity3;
  }
}

/// Rough reference BMI categories for adults only (not applicable to children
/// or teenagers, not exact, and not medical advice).
enum AdultBmiCategory {
  underweight('< 18.5'),
  normal('18.5 – 24.9'),
  overweight('25.0 – 29.9'),
  obesity1('30.0 – 34.9'),
  obesity2('35.0 – 39.9'),
  obesity3('≥ 40.0');

  const AdultBmiCategory(this.rangeLabel);
  final String rangeLabel;
}
