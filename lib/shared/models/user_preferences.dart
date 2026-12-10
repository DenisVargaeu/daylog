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

@immutable
class UserPreferences {
  const UserPreferences({
    this.themeMode = ThemeMode.system,
    this.useDynamicColor = true,
    this.weightUnit = WeightUnit.kg,
    this.heightUnit = HeightUnit.cm,
    this.hydrationUnit = HydrationUnit.ml,
  });

  final ThemeMode themeMode;
  final bool useDynamicColor;
  final WeightUnit weightUnit;
  final HeightUnit heightUnit;
  final HydrationUnit hydrationUnit;

  UserPreferences copyWith({
    ThemeMode? themeMode,
    bool? useDynamicColor,
    WeightUnit? weightUnit,
    HeightUnit? heightUnit,
    HydrationUnit? hydrationUnit,
  }) {
    return UserPreferences(
      themeMode: themeMode ?? this.themeMode,
      useDynamicColor: useDynamicColor ?? this.useDynamicColor,
      weightUnit: weightUnit ?? this.weightUnit,
      heightUnit: heightUnit ?? this.heightUnit,
      hydrationUnit: hydrationUnit ?? this.hydrationUnit,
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
            hydrationUnit == other.hydrationUnit;
  }

  @override
  int get hashCode => Object.hash(
        themeMode,
        useDynamicColor,
        weightUnit,
        heightUnit,
        hydrationUnit,
      );
}
