import 'package:flutter/material.dart';

/// Broad neutral categories for organizing the local food & snack catalog.
enum FoodCategory {
  meal('meal', 'Meal', Icons.restaurant_rounded),
  snack('snack', 'Snack', Icons.cookie_outlined),
  sweet('sweet', 'Sweet', Icons.icecream_outlined),
  fruit('fruit', 'Fruit & Veg', Icons.eco_outlined),
  drink('drink', 'Drink', Icons.local_cafe_outlined),
  other('other', 'Other', Icons.lunch_dining_outlined);

  const FoodCategory(this.key, this.label, this.icon);

  final String key;
  final String label;
  final IconData icon;

  static FoodCategory fromKey(String key) {
    for (final item in values) {
      if (item.key == key) return item;
    }
    return FoodCategory.other;
  }
}

/// An entry in the offline food & snack catalog (starter or user-created).
@immutable
class FoodCatalogItem {
  const FoodCatalogItem({
    required this.id,
    required this.name,
    required this.category,
    required this.servingLabel,
    required this.caloriesPerServing,
    required this.isCustom,
    required this.isArchived,
    required this.createdAt,
  });

  final int id;
  final String name;
  final FoodCategory category;
  final String servingLabel;
  final int caloriesPerServing;
  final bool isCustom;
  final bool isArchived;
  final DateTime createdAt;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is FoodCatalogItem &&
            id == other.id &&
            name == other.name &&
            category == other.category &&
            servingLabel == other.servingLabel &&
            caloriesPerServing == other.caloriesPerServing &&
            isCustom == other.isCustom &&
            isArchived == other.isArchived;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        category,
        servingLabel,
        caloriesPerServing,
        isCustom,
        isArchived,
      );
}

/// A food or snack entry logged on a specific day.
///
/// Stores a snapshot of name, serving label, and kcal per serving so editing or
/// archiving an item in the catalog never alters past journal records.
@immutable
class FoodLogItem {
  const FoodLogItem({
    this.id,
    this.foodItemId,
    required this.foodName,
    required this.servingLabel,
    required this.servings,
    required this.caloriesPerServing,
    required this.totalCalories,
    this.note,
  });

  factory FoodLogItem.fromCatalog(
    FoodCatalogItem item, {
    double servings = 1.0,
    String? note,
  }) {
    final total = (item.caloriesPerServing * servings).round();
    return FoodLogItem(
      foodItemId: item.id > 0 ? item.id : null,
      foodName: item.name,
      servingLabel: item.servingLabel,
      servings: servings,
      caloriesPerServing: item.caloriesPerServing,
      totalCalories: total,
      note: note,
    );
  }

  final int? id;
  final int? foodItemId;
  final String foodName;
  final String servingLabel;
  final double servings;
  final int caloriesPerServing;
  final int totalCalories;
  final String? note;

  /// Human-friendly serving quantity, e.g. `1×`, `0.5×`, `1.5×`, `2×`.
  String get formattedServings {
    if (servings == servings.roundToDouble()) {
      return '${servings.toInt()}×';
    }
    return '${servings.toStringAsFixed(1)}×';
  }

  FoodLogItem copyWith({
    int? id,
    int? foodItemId,
    String? foodName,
    String? servingLabel,
    double? servings,
    int? caloriesPerServing,
    int? totalCalories,
    String? note,
    bool clearNote = false,
  }) {
    final nextServings = servings ?? this.servings;
    final nextCalPerServing = caloriesPerServing ?? this.caloriesPerServing;
    return FoodLogItem(
      id: id ?? this.id,
      foodItemId: foodItemId ?? this.foodItemId,
      foodName: foodName ?? this.foodName,
      servingLabel: servingLabel ?? this.servingLabel,
      servings: nextServings,
      caloriesPerServing: nextCalPerServing,
      totalCalories:
          totalCalories ?? (nextServings * nextCalPerServing).round(),
      note: clearNote ? null : (note ?? this.note),
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is FoodLogItem &&
            id == other.id &&
            foodItemId == other.foodItemId &&
            foodName == other.foodName &&
            servingLabel == other.servingLabel &&
            servings == other.servings &&
            caloriesPerServing == other.caloriesPerServing &&
            totalCalories == other.totalCalories &&
            note == other.note;
  }

  @override
  int get hashCode => Object.hash(
        id,
        foodItemId,
        foodName,
        servingLabel,
        servings,
        caloriesPerServing,
        totalCalories,
        note,
      );
}
