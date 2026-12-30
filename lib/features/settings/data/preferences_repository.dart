import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../shared/models/user_preferences.dart';

/// Persists lightweight user preferences via SharedPreferences.
class PreferencesRepository {
  PreferencesRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _kLanguage = 'daylog_language';
  static const _kThemeMode = 'daylog_theme_mode';
  static const _kUseDynamicColor = 'daylog_use_dynamic_color';
  static const _kColorTheme = 'daylog_color_theme';
  static const _kAmoledDark = 'daylog_amoled_dark';
  static const _kWeightUnit = 'daylog_weight_unit';
  static const _kHeightUnit = 'daylog_height_unit';
  static const _kHydrationUnit = 'daylog_hydration_unit';
  static const _kSuggestionMode = 'daylog_suggestion_mode';
  static const _kExtraActivityMargin = 'daylog_extra_activity_margin_kcal';
  static const _kUseWeightForEstimates = 'daylog_use_weight_for_estimates';
  static const _kHideWidgetDetails = 'daylog_widget_hide_details';
  static const _kSetupCompleted = 'daylog_setup_completed';
  static const _kUserName = 'daylog_user_name';
  static const _kUserGender = 'daylog_user_gender';
  static const _kDailyTargetsEnabled = 'daylog_daily_targets_enabled';
  static const _kTargetHydrationMl = 'daylog_target_hydration_ml';
  static const _kTargetSleepMinutes = 'daylog_target_sleep_minutes';
  static const _kTargetActivityMinutes = 'daylog_target_activity_minutes';
  static const _kStepTrackingEnabled = 'daylog_step_tracking_enabled';
  static const _kTargetDailySteps = 'daylog_target_daily_steps';
  static const _kScreenTimeEnabled = 'daylog_screen_time_enabled';
  static const _kTargetScreenTimeMinutes = 'daylog_target_screen_time_minutes';
  static const _kCornerStyle = 'daylog_corner_style';
  static const _kTextScale = 'daylog_text_scale';
  static const _kLayoutDensity = 'daylog_layout_density';
  static const _kHighContrastBorders = 'daylog_high_contrast_borders';
  static const _kDashboardSectionOrder = 'daylog_dashboard_section_order';
  static const _kDashboardHiddenSections = 'daylog_dashboard_hidden_sections';
  static const _kDashboardStats = 'daylog_dashboard_stats';
  static const _kSmartLogEnabled = 'daylog_smart_log_enabled';
  static const _kWeightGoalEnabled = 'daylog_weight_goal_enabled';
  static const _kWeightGoalType = 'daylog_weight_goal_type';
  static const _kTargetWeightKg = 'daylog_target_weight_kg';
  static const _kTargetBmi = 'daylog_target_bmi';
  static const _kWeightGoalNotifyEnabled = 'daylog_weight_goal_notify_enabled';
  static const _kWeightGoalNotifyHour = 'daylog_weight_goal_notify_hour';
  static const _kWeightGoalNotifyMinute = 'daylog_weight_goal_notify_minute';

  static List<DashboardSectionId> _parseSectionOrder(List<String>? raw) {
    final result = <DashboardSectionId>[];
    final seen = <DashboardSectionId>{};
    if (raw != null) {
      for (final key in raw) {
        final id = DashboardSectionId.tryFromKey(key);
        if (id != null && seen.add(id)) {
          result.add(id);
        }
      }
    }
    for (final id in DashboardSectionId.values) {
      if (seen.add(id)) {
        result.add(id);
      }
    }
    return List.unmodifiable(result);
  }

  static Set<DashboardSectionId> _parseHiddenSections(List<String>? raw) {
    if (raw == null || raw.isEmpty) return const <DashboardSectionId>{};
    final result = <DashboardSectionId>{};
    for (final key in raw) {
      final id = DashboardSectionId.tryFromKey(key);
      if (id != null) result.add(id);
    }
    return Set.unmodifiable(result);
  }

  static List<DashboardStatId> _parseDashboardStats(List<String>? raw) {
    if (raw == null) return UserPreferences.defaultDashboardStats;
    final result = <DashboardStatId>[];
    final seen = <DashboardStatId>{};
    for (final key in raw) {
      final id = DashboardStatId.tryFromKey(key);
      if (id != null && seen.add(id)) {
        result.add(id);
      }
    }
    return List.unmodifiable(result);
  }

  UserPreferences load() {
    final themeStr = _prefs.getString(_kThemeMode);
    final themeMode = switch (themeStr) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    final savedMargin = _prefs.getInt(_kExtraActivityMargin) ?? 200;
    final clampedMargin = savedMargin.clamp(100, 300);
    final rawName = _prefs.getString(_kUserName)?.trim();

    final targetHydration = (_prefs.getInt(_kTargetHydrationMl) ??
            UserPreferences.defaultTargetHydrationMl)
        .clamp(500, 6000);
    final targetSleep = (_prefs.getInt(_kTargetSleepMinutes) ??
            UserPreferences.defaultTargetSleepMinutes)
        .clamp(240, 720);
    final targetActivity = (_prefs.getInt(_kTargetActivityMinutes) ??
            UserPreferences.defaultTargetActivityMinutes)
        .clamp(10, 180);
    final targetSteps = (_prefs.getInt(_kTargetDailySteps) ??
            UserPreferences.defaultTargetDailySteps)
        .clamp(1000, 50000);
    final targetScreenTime = (_prefs.getInt(_kTargetScreenTimeMinutes) ??
            UserPreferences.defaultTargetScreenTimeMinutes)
        .clamp(30, 720);
    final rawTargetWeight = _prefs.getDouble(_kTargetWeightKg);
    final targetWeightKg = (rawTargetWeight != null &&
            rawTargetWeight >= 30.0 &&
            rawTargetWeight <= 250.0)
        ? rawTargetWeight
        : null;
    final rawTargetBmi = _prefs.getDouble(_kTargetBmi);
    final targetBmi =
        (rawTargetBmi != null && rawTargetBmi >= 18.5 && rawTargetBmi <= 40.0)
            ? rawTargetBmi
            : null;
    final weightGoalNotifyHour = (_prefs.getInt(_kWeightGoalNotifyHour) ??
            UserPreferences.defaultWeightGoalNotifyHour)
        .clamp(0, 23);
    final weightGoalNotifyMinute = (_prefs.getInt(_kWeightGoalNotifyMinute) ??
            UserPreferences.defaultWeightGoalNotifyMinute)
        .clamp(0, 59);

    return UserPreferences(
      language: AppLanguage.fromCode(_prefs.getString(_kLanguage)),
      themeMode: themeMode,
      useDynamicColor: _prefs.getBool(_kUseDynamicColor) ?? true,
      colorTheme: AppColorTheme.fromKey(_prefs.getString(_kColorTheme)),
      amoledDark: _prefs.getBool(_kAmoledDark) ?? false,
      weightUnit: WeightUnit.fromName(_prefs.getString(_kWeightUnit)),
      heightUnit: HeightUnit.fromName(_prefs.getString(_kHeightUnit)),
      hydrationUnit: HydrationUnit.fromName(_prefs.getString(_kHydrationUnit)),
      suggestionMode:
          ActivitySuggestionMode.fromName(_prefs.getString(_kSuggestionMode)),
      extraActivityMarginKcal: clampedMargin,
      useWeightForEstimates: _prefs.getBool(_kUseWeightForEstimates) ?? true,
      hideWidgetDetailsWhenLocked: _prefs.getBool(_kHideWidgetDetails) ?? false,
      hasCompletedSetup: _prefs.getBool(_kSetupCompleted) ?? false,
      userName: (rawName == null || rawName.isEmpty) ? null : rawName,
      gender: UserGender.fromKey(_prefs.getString(_kUserGender)),
      dailyTargetsEnabled: _prefs.getBool(_kDailyTargetsEnabled) ?? true,
      targetHydrationMl: targetHydration,
      targetSleepMinutes: targetSleep,
      targetActivityMinutes: targetActivity,
      stepTrackingEnabled: _prefs.getBool(_kStepTrackingEnabled) ?? false,
      targetDailySteps: targetSteps,
      screenTimeEnabled: _prefs.getBool(_kScreenTimeEnabled) ?? false,
      targetScreenTimeMinutes: targetScreenTime,
      cornerStyle: AppCornerStyle.fromKey(_prefs.getString(_kCornerStyle)),
      textScale: AppTextScale.fromKey(_prefs.getString(_kTextScale)),
      layoutDensity:
          AppLayoutDensity.fromKey(_prefs.getString(_kLayoutDensity)),
      highContrastBorders: _prefs.getBool(_kHighContrastBorders) ?? false,
      dashboardSectionOrder:
          _parseSectionOrder(_prefs.getStringList(_kDashboardSectionOrder)),
      hiddenDashboardSections:
          _parseHiddenSections(_prefs.getStringList(_kDashboardHiddenSections)),
      dashboardStats:
          _parseDashboardStats(_prefs.getStringList(_kDashboardStats)),
      smartLogEnabled: _prefs.getBool(_kSmartLogEnabled) ?? true,
      weightGoalEnabled: _prefs.getBool(_kWeightGoalEnabled) ?? false,
      weightGoalType:
          WeightGoalType.fromKey(_prefs.getString(_kWeightGoalType)),
      targetWeightKg: targetWeightKg,
      targetBmi: targetBmi,
      weightGoalNotifyEnabled:
          _prefs.getBool(_kWeightGoalNotifyEnabled) ?? false,
      weightGoalNotifyHour: weightGoalNotifyHour,
      weightGoalNotifyMinute: weightGoalNotifyMinute,
    );
  }

  Future<void> setLanguage(AppLanguage language) async {
    await _prefs.setString(_kLanguage, language.code);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _prefs.setString(_kThemeMode, mode.name);
  }

  Future<void> setUseDynamicColor(bool value) async {
    await _prefs.setBool(_kUseDynamicColor, value);
  }

  Future<void> setColorTheme(AppColorTheme theme) async {
    await _prefs.setString(_kColorTheme, theme.key);
  }

  Future<void> setAmoledDark(bool value) async {
    await _prefs.setBool(_kAmoledDark, value);
  }

  Future<void> setWeightUnit(WeightUnit unit) async {
    await _prefs.setString(_kWeightUnit, unit.name);
  }

  Future<void> setHeightUnit(HeightUnit unit) async {
    await _prefs.setString(_kHeightUnit, unit.name);
  }

  Future<void> setHydrationUnit(HydrationUnit unit) async {
    await _prefs.setString(_kHydrationUnit, unit.name);
  }

  Future<void> setSuggestionMode(ActivitySuggestionMode mode) async {
    await _prefs.setString(_kSuggestionMode, mode.name);
  }

  Future<void> setExtraActivityMarginKcal(int kcal) async {
    await _prefs.setInt(_kExtraActivityMargin, kcal.clamp(100, 300));
  }

  Future<void> setUseWeightForEstimates(bool value) async {
    await _prefs.setBool(_kUseWeightForEstimates, value);
  }

  Future<void> setHideWidgetDetailsWhenLocked(bool value) async {
    await _prefs.setBool(_kHideWidgetDetails, value);
  }

  Future<void> setHasCompletedSetup(bool value) async {
    await _prefs.setBool(_kSetupCompleted, value);
  }

  Future<void> setUserName(String? name) async {
    final trimmed = name?.trim() ?? '';
    if (trimmed.isEmpty) {
      await _prefs.remove(_kUserName);
    } else {
      await _prefs.setString(_kUserName, trimmed);
    }
  }

  Future<void> setGender(UserGender gender) async {
    await _prefs.setString(_kUserGender, gender.key);
  }

  Future<void> setDailyTargetsEnabled(bool value) async {
    await _prefs.setBool(_kDailyTargetsEnabled, value);
  }

  Future<void> setTargetHydrationMl(int ml) async {
    await _prefs.setInt(_kTargetHydrationMl, ml.clamp(500, 6000));
  }

  Future<void> setTargetSleepMinutes(int minutes) async {
    await _prefs.setInt(_kTargetSleepMinutes, minutes.clamp(240, 720));
  }

  Future<void> setTargetActivityMinutes(int minutes) async {
    await _prefs.setInt(_kTargetActivityMinutes, minutes.clamp(10, 180));
  }

  Future<void> setStepTrackingEnabled(bool value) async {
    await _prefs.setBool(_kStepTrackingEnabled, value);
  }

  Future<void> setTargetDailySteps(int steps) async {
    await _prefs.setInt(_kTargetDailySteps, steps.clamp(1000, 50000));
  }

  Future<void> setScreenTimeEnabled(bool value) async {
    await _prefs.setBool(_kScreenTimeEnabled, value);
  }

  Future<void> setTargetScreenTimeMinutes(int minutes) async {
    await _prefs.setInt(_kTargetScreenTimeMinutes, minutes.clamp(30, 720));
  }

  Future<void> setCornerStyle(AppCornerStyle style) async {
    await _prefs.setString(_kCornerStyle, style.key);
  }

  Future<void> setTextScale(AppTextScale scale) async {
    await _prefs.setString(_kTextScale, scale.key);
  }

  Future<void> setLayoutDensity(AppLayoutDensity density) async {
    await _prefs.setString(_kLayoutDensity, density.key);
  }

  Future<void> setHighContrastBorders(bool value) async {
    await _prefs.setBool(_kHighContrastBorders, value);
  }

  Future<void> setDashboardSectionOrder(List<DashboardSectionId> order) async {
    await _prefs.setStringList(
      _kDashboardSectionOrder,
      order.map((e) => e.key).toList(),
    );
  }

  Future<void> setHiddenDashboardSections(
    Set<DashboardSectionId> hidden,
  ) async {
    await _prefs.setStringList(
      _kDashboardHiddenSections,
      hidden.map((e) => e.key).toList(),
    );
  }

  Future<void> setDashboardStats(List<DashboardStatId> stats) async {
    await _prefs.setStringList(
      _kDashboardStats,
      stats.map((e) => e.key).toList(),
    );
  }

  Future<void> setSmartLogEnabled(bool value) async {
    await _prefs.setBool(_kSmartLogEnabled, value);
  }

  Future<void> setWeightGoalConfig({
    required bool enabled,
    required WeightGoalType goalType,
    double? targetWeightKg,
    double? targetBmi,
    required bool notifyEnabled,
    required int notifyHour,
    required int notifyMinute,
  }) async {
    await _prefs.setBool(_kWeightGoalEnabled, enabled);
    await _prefs.setString(_kWeightGoalType, goalType.key);
    if (targetWeightKg == null) {
      await _prefs.remove(_kTargetWeightKg);
    } else {
      await _prefs.setDouble(
        _kTargetWeightKg,
        targetWeightKg.clamp(30.0, 250.0),
      );
    }
    if (targetBmi == null) {
      await _prefs.remove(_kTargetBmi);
    } else {
      await _prefs.setDouble(_kTargetBmi, targetBmi.clamp(18.5, 40.0));
    }
    await _prefs.setBool(_kWeightGoalNotifyEnabled, notifyEnabled);
    await _prefs.setInt(_kWeightGoalNotifyHour, notifyHour.clamp(0, 23));
    await _prefs.setInt(_kWeightGoalNotifyMinute, notifyMinute.clamp(0, 59));
  }
}

/// Overridden in `main.dart` with the initialized [SharedPreferences] instance.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden at app startup',
  );
});

class PreferencesNotifier extends StateNotifier<UserPreferences> {
  PreferencesNotifier(this._repo) : super(_repo.load());

  final PreferencesRepository _repo;

  Future<void> setLanguage(AppLanguage language) async {
    state = state.copyWith(language: language);
    await _repo.setLanguage(language);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _repo.setThemeMode(mode);
  }

  Future<void> setUseDynamicColor(bool enabled) async {
    state = state.copyWith(useDynamicColor: enabled);
    await _repo.setUseDynamicColor(enabled);
  }

  /// Selects a custom handcrafted color palette and automatically turns off
  /// Monet wallpaper dynamic color so the new palette applies immediately.
  Future<void> selectColorTheme(AppColorTheme theme) async {
    state = state.copyWith(
      colorTheme: theme,
      useDynamicColor: false,
    );
    await _repo.setColorTheme(theme);
    await _repo.setUseDynamicColor(false);
  }

  Future<void> setAmoledDark(bool enabled) async {
    state = state.copyWith(amoledDark: enabled);
    await _repo.setAmoledDark(enabled);
  }

  Future<void> setWeightUnit(WeightUnit unit) async {
    state = state.copyWith(weightUnit: unit);
    await _repo.setWeightUnit(unit);
  }

  Future<void> setHeightUnit(HeightUnit unit) async {
    state = state.copyWith(heightUnit: unit);
    await _repo.setHeightUnit(unit);
  }

  Future<void> setHydrationUnit(HydrationUnit unit) async {
    state = state.copyWith(hydrationUnit: unit);
    await _repo.setHydrationUnit(unit);
  }

  Future<void> setSuggestionMode(ActivitySuggestionMode mode) async {
    state = state.copyWith(suggestionMode: mode);
    await _repo.setSuggestionMode(mode);
  }

  Future<void> setExtraActivityMarginKcal(int kcal) async {
    final safe = kcal.clamp(100, 300);
    state = state.copyWith(extraActivityMarginKcal: safe);
    await _repo.setExtraActivityMarginKcal(safe);
  }

  Future<void> setUseWeightForEstimates(bool enabled) async {
    state = state.copyWith(useWeightForEstimates: enabled);
    await _repo.setUseWeightForEstimates(enabled);
  }

  Future<void> setHideWidgetDetailsWhenLocked(bool hidden) async {
    state = state.copyWith(hideWidgetDetailsWhenLocked: hidden);
    await _repo.setHideWidgetDetailsWhenLocked(hidden);
  }

  Future<void> setHasCompletedSetup(bool completed) async {
    state = state.copyWith(hasCompletedSetup: completed);
    await _repo.setHasCompletedSetup(completed);
  }

  Future<void> setUserName(String? name) async {
    final trimmed = name?.trim() ?? '';
    state = trimmed.isEmpty
        ? state.copyWith(clearUserName: true)
        : state.copyWith(userName: trimmed);
    await _repo.setUserName(trimmed);
  }

  Future<void> setGender(UserGender gender) async {
    state = state.copyWith(gender: gender);
    await _repo.setGender(gender);
  }

  Future<void> setDailyTargetsEnabled(bool enabled) async {
    state = state.copyWith(dailyTargetsEnabled: enabled);
    await _repo.setDailyTargetsEnabled(enabled);
  }

  Future<void> setDailyTargets({
    bool? enabled,
    int? hydrationMl,
    int? sleepMinutes,
    int? activityMinutes,
  }) async {
    final safeHydration = hydrationMl?.clamp(500, 6000);
    final safeSleep = sleepMinutes?.clamp(240, 720);
    final safeActivity = activityMinutes?.clamp(10, 180);
    state = state.copyWith(
      dailyTargetsEnabled: enabled,
      targetHydrationMl: safeHydration,
      targetSleepMinutes: safeSleep,
      targetActivityMinutes: safeActivity,
    );
    if (enabled != null) await _repo.setDailyTargetsEnabled(enabled);
    if (safeHydration != null) await _repo.setTargetHydrationMl(safeHydration);
    if (safeSleep != null) await _repo.setTargetSleepMinutes(safeSleep);
    if (safeActivity != null) {
      await _repo.setTargetActivityMinutes(safeActivity);
    }
  }

  Future<void> resetDailyTargets() async {
    await setDailyTargets(
      hydrationMl: UserPreferences.defaultTargetHydrationMl,
      sleepMinutes: UserPreferences.defaultTargetSleepMinutes,
      activityMinutes: UserPreferences.defaultTargetActivityMinutes,
    );
  }

  Future<void> setCornerStyle(AppCornerStyle style) async {
    state = state.copyWith(cornerStyle: style);
    await _repo.setCornerStyle(style);
  }

  Future<void> setTextScale(AppTextScale scale) async {
    state = state.copyWith(textScale: scale);
    await _repo.setTextScale(scale);
  }

  Future<void> setLayoutDensity(AppLayoutDensity density) async {
    state = state.copyWith(layoutDensity: density);
    await _repo.setLayoutDensity(density);
  }

  Future<void> setHighContrastBorders(bool enabled) async {
    state = state.copyWith(highContrastBorders: enabled);
    await _repo.setHighContrastBorders(enabled);
  }

  Future<void> setStepTrackingEnabled(bool enabled) async {
    state = state.copyWith(stepTrackingEnabled: enabled);
    await _repo.setStepTrackingEnabled(enabled);
  }

  Future<void> setTargetDailySteps(int steps) async {
    final safe = steps.clamp(1000, 50000);
    state = state.copyWith(targetDailySteps: safe);
    await _repo.setTargetDailySteps(safe);
  }

  Future<void> setScreenTimeEnabled(bool enabled) async {
    state = state.copyWith(screenTimeEnabled: enabled);
    await _repo.setScreenTimeEnabled(enabled);
  }

  Future<void> setTargetScreenTimeMinutes(int minutes) async {
    final safe = minutes.clamp(30, 720);
    state = state.copyWith(targetScreenTimeMinutes: safe);
    await _repo.setTargetScreenTimeMinutes(safe);
  }

  Future<void> setDashboardSectionVisible(
    DashboardSectionId section,
    bool visible,
  ) async {
    final next = Set<DashboardSectionId>.from(state.hiddenDashboardSections);
    if (visible) {
      next.remove(section);
    } else {
      next.add(section);
    }
    final frozen = Set<DashboardSectionId>.unmodifiable(next);
    state = state.copyWith(hiddenDashboardSections: frozen);
    await _repo.setHiddenDashboardSections(frozen);
  }

  Future<void> reorderDashboardSections(int oldIndex, int newIndex) async {
    final next = List<DashboardSectionId>.from(state.dashboardSectionOrder);
    if (oldIndex < 0 || oldIndex >= next.length) return;
    final targetIndex = newIndex.clamp(0, next.length - 1);
    if (oldIndex == targetIndex) return;
    final moved = next.removeAt(oldIndex);
    next.insert(targetIndex, moved);
    final frozen = List<DashboardSectionId>.unmodifiable(next);
    state = state.copyWith(dashboardSectionOrder: frozen);
    await _repo.setDashboardSectionOrder(frozen);
  }

  Future<void> toggleDashboardStat(DashboardStatId stat, bool enabled) async {
    final next = List<DashboardStatId>.from(state.dashboardStats);
    if (enabled) {
      if (!next.contains(stat)) next.add(stat);
    } else {
      next.remove(stat);
    }
    final frozen = List<DashboardStatId>.unmodifiable(next);
    state = state.copyWith(dashboardStats: frozen);
    await _repo.setDashboardStats(frozen);
  }

  Future<void> applyDashboardPreset(DashboardPreset preset) async {
    late final List<DashboardSectionId> order;
    late final Set<DashboardSectionId> hidden;
    late final List<DashboardStatId> stats;

    switch (preset) {
      case DashboardPreset.balanced:
        order = UserPreferences.defaultDashboardSectionOrder;
        hidden = const <DashboardSectionId>{};
        stats = UserPreferences.defaultDashboardStats;
      case DashboardPreset.minimal:
        order = const [
          DashboardSectionId.todaySummary,
          DashboardSectionId.quickActions,
          DashboardSectionId.todayStats,
          DashboardSectionId.recentEntries,
          DashboardSectionId.dailyRings,
          DashboardSectionId.quickMood,
          DashboardSectionId.steps,
          DashboardSectionId.screenTime,
          DashboardSectionId.medications,
          DashboardSectionId.reading,
          DashboardSectionId.weeklyRhythm,
          DashboardSectionId.highlights,
        ];
        hidden = const {
          DashboardSectionId.dailyRings,
          DashboardSectionId.quickMood,
          DashboardSectionId.steps,
          DashboardSectionId.screenTime,
          DashboardSectionId.medications,
          DashboardSectionId.reading,
          DashboardSectionId.weeklyRhythm,
          DashboardSectionId.highlights,
        };
        stats = const [
          DashboardStatId.mood,
          DashboardStatId.sleep,
          DashboardStatId.water,
        ];
      case DashboardPreset.active:
        order = const [
          DashboardSectionId.dailyRings,
          DashboardSectionId.quickActions,
          DashboardSectionId.todayStats,
          DashboardSectionId.steps,
          DashboardSectionId.weeklyRhythm,
          DashboardSectionId.todaySummary,
          DashboardSectionId.recentEntries,
          DashboardSectionId.highlights,
          DashboardSectionId.quickMood,
          DashboardSectionId.medications,
          DashboardSectionId.reading,
          DashboardSectionId.screenTime,
        ];
        hidden = const {
          DashboardSectionId.medications,
          DashboardSectionId.reading,
          DashboardSectionId.screenTime,
        };
        stats = const [
          DashboardStatId.activity,
          DashboardStatId.steps,
          DashboardStatId.energy,
          DashboardStatId.water,
          DashboardStatId.sleep,
        ];
      case DashboardPreset.wellness:
        order = const [
          DashboardSectionId.todaySummary,
          DashboardSectionId.quickMood,
          DashboardSectionId.todayStats,
          DashboardSectionId.medications,
          DashboardSectionId.reading,
          DashboardSectionId.screenTime,
          DashboardSectionId.weeklyRhythm,
          DashboardSectionId.highlights,
          DashboardSectionId.recentEntries,
          DashboardSectionId.quickActions,
          DashboardSectionId.dailyRings,
          DashboardSectionId.steps,
        ];
        hidden = const {
          DashboardSectionId.quickActions,
          DashboardSectionId.steps,
        };
        stats = const [
          DashboardStatId.mood,
          DashboardStatId.sleep,
          DashboardStatId.water,
          DashboardStatId.habits,
          DashboardStatId.weight,
          DashboardStatId.screenTime,
        ];
    }

    state = state.copyWith(
      dashboardSectionOrder: order,
      hiddenDashboardSections: hidden,
      dashboardStats: stats,
    );
    await _repo.setDashboardSectionOrder(order);
    await _repo.setHiddenDashboardSections(hidden);
    await _repo.setDashboardStats(stats);
  }

  Future<void> resetDashboardLayout() async {
    await applyDashboardPreset(DashboardPreset.balanced);
  }

  Future<void> setSmartLogEnabled(bool enabled) async {
    state = state.copyWith(smartLogEnabled: enabled);
    await _repo.setSmartLogEnabled(enabled);
  }

  Future<void> setWeightGoalConfig({
    required bool enabled,
    required WeightGoalType goalType,
    double? targetWeightKg,
    double? targetBmi,
    required bool notifyEnabled,
    required int notifyHour,
    required int notifyMinute,
  }) async {
    final safeWeight = targetWeightKg?.clamp(30.0, 250.0).toDouble();
    final safeBmi = targetBmi?.clamp(18.5, 40.0).toDouble();
    final safeHour = notifyHour.clamp(0, 23);
    final safeMinute = notifyMinute.clamp(0, 59);
    state = state.copyWith(
      weightGoalEnabled: enabled,
      weightGoalType: goalType,
      targetWeightKg: safeWeight,
      clearTargetWeightKg: safeWeight == null,
      targetBmi: safeBmi,
      clearTargetBmi: safeBmi == null,
      weightGoalNotifyEnabled: notifyEnabled,
      weightGoalNotifyHour: safeHour,
      weightGoalNotifyMinute: safeMinute,
    );
    await _repo.setWeightGoalConfig(
      enabled: enabled,
      goalType: goalType,
      targetWeightKg: safeWeight,
      targetBmi: safeBmi,
      notifyEnabled: notifyEnabled,
      notifyHour: safeHour,
      notifyMinute: safeMinute,
    );
  }
}

final userPreferencesProvider =
    StateNotifierProvider<PreferencesNotifier, UserPreferences>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return PreferencesNotifier(PreferencesRepository(prefs));
});
