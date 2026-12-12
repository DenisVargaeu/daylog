import 'package:flutter/material.dart';

enum WeightUnit {
  kg('kg', 'Kilograms (kg)'),
  lb('lb', 'Pounds (lb)');

  const WeightUnit(this.symbol, this.label);
  final String symbol;
  final String label;

  static WeightUnit fromName(String? value) {
    return values.firstWhere((e) => e.name == value, orElse: () => kg);
  }
}

enum HeightUnit {
  cm('cm', 'Centimeters (cm)'),
  ftIn('ft/in', 'Feet & inches (ft/in)');

  const HeightUnit(this.symbol, this.label);
  final String symbol;
  final String label;

  static HeightUnit fromName(String? value) {
    return values.firstWhere((e) => e.name == value, orElse: () => cm);
  }
}

enum HydrationUnit {
  ml('ml', 'Milliliters / Liters'),
  flOz('fl oz', 'Fluid ounces (fl oz)');

  const HydrationUnit(this.symbol, this.label);
  final String symbol;
  final String label;

  static HydrationUnit fromName(String? value) {
    return values.firstWhere((e) => e.name == value, orElse: () => ml);
  }
}

/// Controls the optional Activity Ideas tab and how approximate movement
/// suggestions relate to today's logged food & snack estimates.
enum ActivitySuggestionMode {
  balance('Balance', 'Roughly match logged food & snack intake (~0 net)'),
  extra('Extra active', 'Go beyond logged intake into an active margin'),
  off('Off', 'Hide the Activity Ideas tab from navigation');

  const ActivitySuggestionMode(this.label, this.description);
  final String label;
  final String description;

  static ActivitySuggestionMode fromName(String? value) {
    return values.firstWhere((e) => e.name == value, orElse: () => balance);
  }
}

@immutable
class UserPreferences {
  const UserPreferences({
    this.themeMode = ThemeMode.system,
    this.useDynamicColor = true,
    this.weightUnit = WeightUnit.kg,
    this.heightUnit = HeightUnit.cm,
    this.hydrationUnit = HydrationUnit.ml,
    this.suggestionMode = ActivitySuggestionMode.balance,
    this.extraActivityMarginKcal = 200,
    this.hasCompletedSetup = false,
  });

  final ThemeMode themeMode;
  final bool useDynamicColor;
  final WeightUnit weightUnit;
  final HeightUnit heightUnit;
  final HydrationUnit hydrationUnit;
  final ActivitySuggestionMode suggestionMode;
  final int extraActivityMarginKcal;
  final bool hasCompletedSetup;

  UserPreferences copyWith({
    ThemeMode? themeMode,
    bool? useDynamicColor,
    WeightUnit? weightUnit,
    HeightUnit? heightUnit,
    HydrationUnit? hydrationUnit,
    ActivitySuggestionMode? suggestionMode,
    int? extraActivityMarginKcal,
    bool? hasCompletedSetup,
  }) {
    return UserPreferences(
      themeMode: themeMode ?? this.themeMode,
      useDynamicColor: useDynamicColor ?? this.useDynamicColor,
      weightUnit: weightUnit ?? this.weightUnit,
      heightUnit: heightUnit ?? this.heightUnit,
      hydrationUnit: hydrationUnit ?? this.hydrationUnit,
      suggestionMode: suggestionMode ?? this.suggestionMode,
      extraActivityMarginKcal:
          extraActivityMarginKcal ?? this.extraActivityMarginKcal,
      hasCompletedSetup: hasCompletedSetup ?? this.hasCompletedSetup,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is UserPreferences &&
            themeMode == other.themeMode &&
            useDynamicColor == other.useDynamicColor &&
            weightUnit == other.weightUnit &&
            heightUnit == other.heightUnit &&
            hydrationUnit == other.hydrationUnit &&
            suggestionMode == other.suggestionMode &&
            extraActivityMarginKcal == other.extraActivityMarginKcal &&
            hasCompletedSetup == other.hasCompletedSetup;
  }

  @override
  int get hashCode => Object.hash(
        themeMode,
        useDynamicColor,
        weightUnit,
        heightUnit,
        hydrationUnit,
        suggestionMode,
        extraActivityMarginKcal,
        hasCompletedSetup,
      );
}
