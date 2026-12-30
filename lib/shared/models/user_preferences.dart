import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Handcrafted Material 3 Expressive color themes for Daylog.
enum AppColorTheme {
  forest(
    'forest',
    'Forest',
    Color(0xFF2B6A58),
    Color(0xFF52B788),
  ),
  ocean(
    'ocean',
    'Ocean',
    Color(0xFF1B658E),
    Color(0xFF56A8D8),
  ),
  terracotta(
    'terracotta',
    'Terracotta',
    Color(0xFFB5533C),
    Color(0xFFE08B6D),
  ),
  indigo(
    'indigo',
    'Indigo',
    Color(0xFF4355B9),
    Color(0xFF8393E8),
  ),
  sage(
    'sage',
    'Sage',
    Color(0xFF4E7A51),
    Color(0xFF8BB88E),
  ),
  amber(
    'amber',
    'Amber',
    Color(0xFF9C6514),
    Color(0xFFDBA44B),
  ),
  rose(
    'rose',
    'Rose',
    Color(0xFFA94366),
    Color(0xFFE689A8),
  ),
  slate(
    'slate',
    'Slate',
    Color(0xFF475B6B),
    Color(0xFF8AA4B8),
  );

  const AppColorTheme(
    this.key,
    this.label,
    this.seedColor,
    this.accentPreviewColor,
  );

  final String key;
  final String label;
  final Color seedColor;
  final Color accentPreviewColor;

  static AppColorTheme fromKey(String? key) {
    return values.firstWhere((e) => e.key == key, orElse: () => forest);
  }
}

/// Supported application display languages (English is the default).
enum AppLanguage {
  en('en', 'English', 'English'),
  sk('sk', 'Slovenčina', 'Slovak'),
  de('de', 'Deutsch', 'German');

  const AppLanguage(this.code, this.nativeName, this.englishName);

  final String code;
  final String nativeName;
  final String englishName;

  Locale get locale => Locale(code);

  static AppLanguage fromCode(String? code) {
    return values.firstWhere((e) => e.code == code, orElse: () => en);
  }
}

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

/// Optional corner roundness style for Material 3 surfaces and controls.
enum AppCornerStyle {
  soft('soft', 24.0, 20.0),
  rounded('rounded', 18.0, 16.0),
  compact('compact', 11.0, 10.0);

  const AppCornerStyle(this.key, this.containerRadius, this.inputRadius);

  final String key;
  final double containerRadius;
  final double inputRadius;

  static AppCornerStyle fromKey(String? key) {
    return values.firstWhere((e) => e.key == key, orElse: () => rounded);
  }
}

/// Optional in-app text scale multiplier layered cleanly on top of system font scale.
enum AppTextScale {
  compact('compact', 0.92),
  normal('normal', 1.0),
  comfortable('comfortable', 1.08),
  large('large', 1.16);

  const AppTextScale(this.key, this.factor);

  final String key;
  final double factor;

  static AppTextScale fromKey(String? key) {
    return values.firstWhere((e) => e.key == key, orElse: () => normal);
  }
}

/// Optional UI layout density controlling padding and tap target compactness.
enum AppLayoutDensity {
  comfortable('comfortable'),
  compact('compact');

  const AppLayoutDensity(this.key);

  final String key;

  static AppLayoutDensity fromKey(String? key) {
    return values.firstWhere((e) => e.key == key, orElse: () => comfortable);
  }
}

/// Optional user gender preference set during onboarding or in Settings.
enum UserGender {
  preferNotToSay('prefer_not_to_say'),
  female('female'),
  male('male'),
  other('other');

  const UserGender(this.key);

  final String key;

  static UserGender fromKey(String? key) {
    return values.firstWhere((e) => e.key == key, orElse: () => preferNotToSay);
  }
}

/// Configurable sections rendered on the Home dashboard.
enum DashboardSectionId {
  todaySummary('today_summary'),
  quickActions('quick_actions'),
  dailyRings('daily_rings'),
  quickMood('quick_mood'),
  todayStats('today_stats'),
  steps('steps'),
  screenTime('screen_time'),
  medications('medications'),
  reading('reading'),
  weeklyRhythm('weekly_rhythm'),
  highlights('highlights'),
  recentEntries('recent_entries');

  const DashboardSectionId(this.key);

  final String key;

  static DashboardSectionId? tryFromKey(String? key) {
    if (key == null) return null;
    for (final value in values) {
      if (value.key == key) return value;
    }
    return null;
  }
}

/// Individual stat tiles that users can pick for the Today's Stats grid.
enum DashboardStatId {
  mood('mood'),
  sleep('sleep'),
  water('water'),
  energy('energy'),
  activity('activity'),
  habits('habits'),
  weight('weight'),
  steps('steps'),
  screenTime('screen_time'),
  caffeine('caffeine');

  const DashboardStatId(this.key);

  final String key;

  static DashboardStatId? tryFromKey(String? key) {
    if (key == null) return null;
    for (final value in values) {
      if (value.key == key) return value;
    }
    return null;
  }
}

/// Optional personal weight / adult-BMI trend target mode.
enum WeightGoalType {
  weight('weight'),
  bmi('bmi');

  const WeightGoalType(this.key);

  final String key;

  static WeightGoalType fromKey(String? key) {
    return values.firstWhere((e) => e.key == key, orElse: () => weight);
  }
}

/// Curated one-tap dashboard layout presets.
enum DashboardPreset {
  balanced('balanced'),
  minimal('minimal'),
  active('active'),
  wellness('wellness');

  const DashboardPreset(this.key);

  final String key;
}

@immutable
class UserPreferences {
  const UserPreferences({
    this.language = AppLanguage.en,
    this.themeMode = ThemeMode.system,
    this.useDynamicColor = true,
    this.colorTheme = AppColorTheme.forest,
    this.amoledDark = false,
    this.weightUnit = WeightUnit.kg,
    this.heightUnit = HeightUnit.cm,
    this.hydrationUnit = HydrationUnit.ml,
    this.suggestionMode = ActivitySuggestionMode.balance,
    this.extraActivityMarginKcal = 200,
    this.useWeightForEstimates = true,
    this.hideWidgetDetailsWhenLocked = false,
    this.hasCompletedSetup = false,
    this.userName,
    this.gender = UserGender.preferNotToSay,
    this.dailyTargetsEnabled = true,
    this.targetHydrationMl = defaultTargetHydrationMl,
    this.targetSleepMinutes = defaultTargetSleepMinutes,
    this.targetActivityMinutes = defaultTargetActivityMinutes,
    this.stepTrackingEnabled = false,
    this.targetDailySteps = defaultTargetDailySteps,
    this.screenTimeEnabled = false,
    this.targetScreenTimeMinutes = defaultTargetScreenTimeMinutes,
    this.cornerStyle = AppCornerStyle.rounded,
    this.textScale = AppTextScale.normal,
    this.layoutDensity = AppLayoutDensity.comfortable,
    this.highContrastBorders = false,
    this.dashboardSectionOrder = defaultDashboardSectionOrder,
    this.hiddenDashboardSections = const <DashboardSectionId>{},
    this.dashboardStats = defaultDashboardStats,
    this.smartLogEnabled = true,
    this.weightGoalEnabled = false,
    this.weightGoalType = WeightGoalType.weight,
    this.targetWeightKg,
    this.targetBmi,
    this.weightGoalNotifyEnabled = false,
    this.weightGoalNotifyHour = defaultWeightGoalNotifyHour,
    this.weightGoalNotifyMinute = 0,
  });

  static const int defaultTargetHydrationMl = 2000;
  static const int defaultTargetSleepMinutes = 480; // 8h 0m
  static const int defaultTargetActivityMinutes = 30;
  static const int defaultTargetDailySteps = 8000;
  static const int defaultTargetScreenTimeMinutes = 180; // 3h 0m
  static const int defaultWeightGoalNotifyHour = 20; // 20:00 (8:00 PM)
  static const int defaultWeightGoalNotifyMinute = 0;

  static const List<DashboardSectionId> defaultDashboardSectionOrder =
      DashboardSectionId.values;

  static const List<DashboardStatId> defaultDashboardStats = [
    DashboardStatId.mood,
    DashboardStatId.sleep,
    DashboardStatId.water,
    DashboardStatId.energy,
  ];

  final AppLanguage language;
  final ThemeMode themeMode;
  final bool useDynamicColor;
  final AppColorTheme colorTheme;
  final bool amoledDark;
  final WeightUnit weightUnit;
  final HeightUnit heightUnit;
  final HydrationUnit hydrationUnit;
  final ActivitySuggestionMode suggestionMode;
  final int extraActivityMarginKcal;
  final bool useWeightForEstimates;
  final bool hideWidgetDetailsWhenLocked;
  final bool hasCompletedSetup;
  final String? userName;
  final UserGender gender;
  final bool dailyTargetsEnabled;
  final int targetHydrationMl;
  final int targetSleepMinutes;
  final int targetActivityMinutes;
  final bool stepTrackingEnabled;
  final int targetDailySteps;
  final bool screenTimeEnabled;
  final int targetScreenTimeMinutes;
  final AppCornerStyle cornerStyle;
  final AppTextScale textScale;
  final AppLayoutDensity layoutDensity;
  final bool highContrastBorders;
  final List<DashboardSectionId> dashboardSectionOrder;
  final Set<DashboardSectionId> hiddenDashboardSections;
  final List<DashboardStatId> dashboardStats;
  final bool smartLogEnabled;
  final bool weightGoalEnabled;
  final WeightGoalType weightGoalType;
  final double? targetWeightKg;
  final double? targetBmi;
  final bool weightGoalNotifyEnabled;
  final int weightGoalNotifyHour;
  final int weightGoalNotifyMinute;

  String? get trimmedUserName {
    final trimmed = userName?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  bool isDashboardSectionVisible(DashboardSectionId id) =>
      !hiddenDashboardSections.contains(id);

  int get visibleDashboardSectionCount =>
      DashboardSectionId.values.length - hiddenDashboardSections.length;

  bool get isDashboardCustomized =>
      hiddenDashboardSections.isNotEmpty ||
      !listEquals(dashboardSectionOrder, defaultDashboardSectionOrder) ||
      !listEquals(dashboardStats, defaultDashboardStats);

  UserPreferences copyWith({
    AppLanguage? language,
    ThemeMode? themeMode,
    bool? useDynamicColor,
    AppColorTheme? colorTheme,
    bool? amoledDark,
    WeightUnit? weightUnit,
    HeightUnit? heightUnit,
    HydrationUnit? hydrationUnit,
    ActivitySuggestionMode? suggestionMode,
    int? extraActivityMarginKcal,
    bool? useWeightForEstimates,
    bool? hideWidgetDetailsWhenLocked,
    bool? hasCompletedSetup,
    String? userName,
    bool clearUserName = false,
    UserGender? gender,
    bool? dailyTargetsEnabled,
    int? targetHydrationMl,
    int? targetSleepMinutes,
    int? targetActivityMinutes,
    bool? stepTrackingEnabled,
    int? targetDailySteps,
    bool? screenTimeEnabled,
    int? targetScreenTimeMinutes,
    AppCornerStyle? cornerStyle,
    AppTextScale? textScale,
    AppLayoutDensity? layoutDensity,
    bool? highContrastBorders,
    List<DashboardSectionId>? dashboardSectionOrder,
    Set<DashboardSectionId>? hiddenDashboardSections,
    List<DashboardStatId>? dashboardStats,
    bool? smartLogEnabled,
    bool? weightGoalEnabled,
    WeightGoalType? weightGoalType,
    double? targetWeightKg,
    bool clearTargetWeightKg = false,
    double? targetBmi,
    bool clearTargetBmi = false,
    bool? weightGoalNotifyEnabled,
    int? weightGoalNotifyHour,
    int? weightGoalNotifyMinute,
  }) {
    return UserPreferences(
      language: language ?? this.language,
      themeMode: themeMode ?? this.themeMode,
      useDynamicColor: useDynamicColor ?? this.useDynamicColor,
      colorTheme: colorTheme ?? this.colorTheme,
      amoledDark: amoledDark ?? this.amoledDark,
      weightUnit: weightUnit ?? this.weightUnit,
      heightUnit: heightUnit ?? this.heightUnit,
      hydrationUnit: hydrationUnit ?? this.hydrationUnit,
      suggestionMode: suggestionMode ?? this.suggestionMode,
      extraActivityMarginKcal:
          extraActivityMarginKcal ?? this.extraActivityMarginKcal,
      useWeightForEstimates:
          useWeightForEstimates ?? this.useWeightForEstimates,
      hideWidgetDetailsWhenLocked:
          hideWidgetDetailsWhenLocked ?? this.hideWidgetDetailsWhenLocked,
      hasCompletedSetup: hasCompletedSetup ?? this.hasCompletedSetup,
      userName: clearUserName ? null : (userName ?? this.userName),
      gender: gender ?? this.gender,
      dailyTargetsEnabled: dailyTargetsEnabled ?? this.dailyTargetsEnabled,
      targetHydrationMl: targetHydrationMl ?? this.targetHydrationMl,
      targetSleepMinutes: targetSleepMinutes ?? this.targetSleepMinutes,
      targetActivityMinutes:
          targetActivityMinutes ?? this.targetActivityMinutes,
      stepTrackingEnabled: stepTrackingEnabled ?? this.stepTrackingEnabled,
      targetDailySteps: targetDailySteps ?? this.targetDailySteps,
      screenTimeEnabled: screenTimeEnabled ?? this.screenTimeEnabled,
      targetScreenTimeMinutes:
          targetScreenTimeMinutes ?? this.targetScreenTimeMinutes,
      cornerStyle: cornerStyle ?? this.cornerStyle,
      textScale: textScale ?? this.textScale,
      layoutDensity: layoutDensity ?? this.layoutDensity,
      highContrastBorders: highContrastBorders ?? this.highContrastBorders,
      dashboardSectionOrder:
          dashboardSectionOrder ?? this.dashboardSectionOrder,
      hiddenDashboardSections:
          hiddenDashboardSections ?? this.hiddenDashboardSections,
      dashboardStats: dashboardStats ?? this.dashboardStats,
      smartLogEnabled: smartLogEnabled ?? this.smartLogEnabled,
      weightGoalEnabled: weightGoalEnabled ?? this.weightGoalEnabled,
      weightGoalType: weightGoalType ?? this.weightGoalType,
      targetWeightKg:
          clearTargetWeightKg ? null : (targetWeightKg ?? this.targetWeightKg),
      targetBmi: clearTargetBmi ? null : (targetBmi ?? this.targetBmi),
      weightGoalNotifyEnabled:
          weightGoalNotifyEnabled ?? this.weightGoalNotifyEnabled,
      weightGoalNotifyHour: weightGoalNotifyHour ?? this.weightGoalNotifyHour,
      weightGoalNotifyMinute:
          weightGoalNotifyMinute ?? this.weightGoalNotifyMinute,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is UserPreferences &&
            language == other.language &&
            themeMode == other.themeMode &&
            useDynamicColor == other.useDynamicColor &&
            colorTheme == other.colorTheme &&
            amoledDark == other.amoledDark &&
            weightUnit == other.weightUnit &&
            heightUnit == other.heightUnit &&
            hydrationUnit == other.hydrationUnit &&
            suggestionMode == other.suggestionMode &&
            extraActivityMarginKcal == other.extraActivityMarginKcal &&
            useWeightForEstimates == other.useWeightForEstimates &&
            hideWidgetDetailsWhenLocked == other.hideWidgetDetailsWhenLocked &&
            hasCompletedSetup == other.hasCompletedSetup &&
            userName == other.userName &&
            gender == other.gender &&
            dailyTargetsEnabled == other.dailyTargetsEnabled &&
            targetHydrationMl == other.targetHydrationMl &&
            targetSleepMinutes == other.targetSleepMinutes &&
            targetActivityMinutes == other.targetActivityMinutes &&
            stepTrackingEnabled == other.stepTrackingEnabled &&
            targetDailySteps == other.targetDailySteps &&
            screenTimeEnabled == other.screenTimeEnabled &&
            targetScreenTimeMinutes == other.targetScreenTimeMinutes &&
            cornerStyle == other.cornerStyle &&
            textScale == other.textScale &&
            layoutDensity == other.layoutDensity &&
            highContrastBorders == other.highContrastBorders &&
            listEquals(dashboardSectionOrder, other.dashboardSectionOrder) &&
            setEquals(hiddenDashboardSections, other.hiddenDashboardSections) &&
            listEquals(dashboardStats, other.dashboardStats) &&
            smartLogEnabled == other.smartLogEnabled &&
            weightGoalEnabled == other.weightGoalEnabled &&
            weightGoalType == other.weightGoalType &&
            targetWeightKg == other.targetWeightKg &&
            targetBmi == other.targetBmi &&
            weightGoalNotifyEnabled == other.weightGoalNotifyEnabled &&
            weightGoalNotifyHour == other.weightGoalNotifyHour &&
            weightGoalNotifyMinute == other.weightGoalNotifyMinute;
  }

  @override
  int get hashCode => Object.hashAll([
        language,
        themeMode,
        useDynamicColor,
        colorTheme,
        amoledDark,
        weightUnit,
        heightUnit,
        hydrationUnit,
        suggestionMode,
        extraActivityMarginKcal,
        useWeightForEstimates,
        hideWidgetDetailsWhenLocked,
        hasCompletedSetup,
        userName,
        gender,
        dailyTargetsEnabled,
        targetHydrationMl,
        targetSleepMinutes,
        targetActivityMinutes,
        stepTrackingEnabled,
        targetDailySteps,
        screenTimeEnabled,
        targetScreenTimeMinutes,
        cornerStyle,
        textScale,
        layoutDensity,
        highContrastBorders,
        Object.hashAll(dashboardSectionOrder),
        Object.hashAllUnordered(hiddenDashboardSections),
        Object.hashAll(dashboardStats),
        smartLogEnabled,
        weightGoalEnabled,
        weightGoalType,
        targetWeightKg,
        targetBmi,
        weightGoalNotifyEnabled,
        weightGoalNotifyHour,
        weightGoalNotifyMinute,
      ]);
}
