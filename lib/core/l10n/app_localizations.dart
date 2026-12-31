import 'package:flutter/material.dart';

import '../../features/analytics/domain/analytics_calculator.dart';
import '../utils/unit_converter.dart';
import '../../shared/models/activity_type.dart';
import '../../shared/models/caffeine_and_tags.dart';
import '../../shared/models/food_item.dart';
import '../../shared/models/mood_level.dart';
import '../../shared/models/sleep_quality.dart';
import '../../shared/models/user_preferences.dart';
import 'translations_de.dart';
import 'translations_en.dart';
import 'translations_sk.dart';

/// Lightweight, offline, zero-codegen localization engine supporting
/// English (`en`, default), Slovak (`sk`), and German (`de`).
class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('sk'),
    Locale('de'),
  ];

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const Map<String, Map<String, String>> _dictionaries = {
    'en': translationsEn,
    'sk': translationsSk,
    'de': translationsDe,
  };

  /// Exposes raw translation maps for automated parity tests.
  static Map<String, Map<String, String>> get dictionaries => _dictionaries;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        const AppLocalizations(Locale('en'));
  }

  String get languageCode => _dictionaries.containsKey(locale.languageCode)
      ? locale.languageCode
      : 'en';

  /// Looks up [key] in the active language, falling back cleanly to English.
  String t(String key) {
    return _dictionaries[languageCode]?[key] ?? translationsEn[key] ?? key;
  }

  /// Looks up [key] and replaces `{placeholder}` tokens with [params].
  String tf(String key, Map<String, Object> params) {
    var result = t(key);
    params.forEach((name, value) {
      result = result.replaceAll('{$name}', value.toString());
    });
    return result;
  }

  String greetingForHour(int hour) {
    if (hour < 5) return t('greeting_late_night');
    if (hour < 12) return t('greeting_morning');
    if (hour < 17) return t('greeting_afternoon');
    return t('greeting_evening');
  }

  String entriesCount(int n) =>
      tf(n == 1 ? 'entry_one' : 'entry_many', {'n': n});

  String habitsCount(int n) =>
      tf(n == 1 ? 'habit_one' : 'habit_many', {'n': n});

  String sectionsWord(int n) => t(n == 1 ? 'section_one' : 'section_many');

  String daysCount(int n) => tf(n == 1 ? 'day_one' : 'day_many', {'n': n});

  String booksCount(int n) =>
      tf(n == 1 ? 'reading_book_one' : 'reading_book_many', {'n': n});

  String pagesCount(int n) =>
      tf(n == 1 ? 'reading_page_one' : 'reading_page_many', {'n': n});

  String themeModeLabel(ThemeMode mode) => switch (mode) {
        ThemeMode.system => t('theme_system'),
        ThemeMode.light => t('theme_light'),
        ThemeMode.dark => t('theme_dark'),
      };

  String colorThemeLabel(AppColorTheme theme) => switch (theme) {
        AppColorTheme.forest => t('color_theme_forest'),
        AppColorTheme.ocean => t('color_theme_ocean'),
        AppColorTheme.terracotta => t('color_theme_terracotta'),
        AppColorTheme.indigo => t('color_theme_indigo'),
        AppColorTheme.sage => t('color_theme_sage'),
        AppColorTheme.amber => t('color_theme_amber'),
        AppColorTheme.rose => t('color_theme_rose'),
        AppColorTheme.slate => t('color_theme_slate'),
      };

  String cornerStyleLabel(AppCornerStyle style) => switch (style) {
        AppCornerStyle.soft => t('appearance_corner_soft'),
        AppCornerStyle.rounded => t('appearance_corner_balanced'),
        AppCornerStyle.compact => t('appearance_corner_crisp'),
      };

  String textScaleLabel(AppTextScale scale) => switch (scale) {
        AppTextScale.compact => t('appearance_text_small'),
        AppTextScale.normal => t('appearance_text_default'),
        AppTextScale.comfortable => t('appearance_text_large'),
        AppTextScale.large => t('appearance_text_xl'),
      };

  String layoutDensityLabel(AppLayoutDensity density) => switch (density) {
        AppLayoutDensity.comfortable => t('appearance_density_airy'),
        AppLayoutDensity.compact => t('appearance_density_compact'),
      };

  String suggestionModeLabel(ActivitySuggestionMode mode) => switch (mode) {
        ActivitySuggestionMode.balance => t('mode_balance'),
        ActivitySuggestionMode.extra => t('mode_extra'),
        ActivitySuggestionMode.off => t('mode_off'),
      };

  String suggestionModeDescription(ActivitySuggestionMode mode) =>
      switch (mode) {
        ActivitySuggestionMode.balance => t('mode_balance_desc'),
        ActivitySuggestionMode.extra => t('mode_extra_desc'),
        ActivitySuggestionMode.off => t('mode_off_desc'),
      };

  String moodLabel(MoodLevel mood) => switch (mood) {
        MoodLevel.veryLow => t('mood_very_low'),
        MoodLevel.low => t('mood_low'),
        MoodLevel.neutral => t('mood_neutral'),
        MoodLevel.good => t('mood_good'),
        MoodLevel.great => t('mood_great'),
      };

  String sleepQualityLabel(SleepQuality quality) => switch (quality) {
        SleepQuality.restless => t('sleep_q_restless'),
        SleepQuality.fair => t('sleep_q_fair'),
        SleepQuality.okay => t('sleep_q_okay'),
        SleepQuality.good => t('sleep_q_good'),
        SleepQuality.restorative => t('sleep_q_restorative'),
      };

  String activityTypeLabel(ActivityType type) => switch (type) {
        ActivityType.walk => t('activity_walk'),
        ActivityType.run => t('activity_run'),
        ActivityType.cycle => t('activity_cycle'),
        ActivityType.strength => t('activity_strength'),
        ActivityType.yoga => t('activity_yoga'),
        ActivityType.swim => t('activity_swim'),
        ActivityType.stretch => t('activity_stretch'),
        ActivityType.hike => t('activity_hike'),
        ActivityType.sport => t('activity_sport'),
        ActivityType.breathing => t('activity_breathing'),
        ActivityType.other => t('activity_other'),
      };

  String activityIntensityLabel(ActivityIntensity intensity) =>
      switch (intensity) {
        ActivityIntensity.light => t('intensity_light'),
        ActivityIntensity.moderate => t('intensity_moderate'),
        ActivityIntensity.vigorous => t('intensity_vigorous'),
      };

  String foodCategoryLabel(FoodCategory category) => switch (category) {
        FoodCategory.meal => t('food_cat_meal'),
        FoodCategory.snack => t('food_cat_snack'),
        FoodCategory.sweet => t('food_cat_sweet'),
        FoodCategory.fruit => t('food_cat_fruit'),
        FoodCategory.drink => t('food_cat_drink'),
        FoodCategory.other => t('food_cat_other'),
      };

  String caffeineDrinkLabel(CaffeineDrinkType type) => switch (type) {
        CaffeineDrinkType.espresso => t('caff_drink_espresso'),
        CaffeineDrinkType.coffee => t('caff_drink_coffee'),
        CaffeineDrinkType.latte => t('caff_drink_latte'),
        CaffeineDrinkType.tea => t('caff_drink_tea'),
        CaffeineDrinkType.matcha => t('caff_drink_matcha'),
        CaffeineDrinkType.energyDrink => t('caff_drink_energy'),
        CaffeineDrinkType.cola => t('caff_drink_cola'),
        CaffeineDrinkType.custom => t('caff_drink_custom'),
      };

  String dayTagLabel(String rawKey) {
    final builtIn = BuiltInDayTag.tryFromKey(rawKey);
    if (builtIn == null) return rawKey;
    return switch (builtIn) {
      BuiltInDayTag.headache => t('tag_headache'),
      BuiltInDayTag.fatigue => t('tag_fatigue'),
      BuiltInDayTag.soreness => t('tag_soreness'),
      BuiltInDayTag.illness => t('tag_illness'),
      BuiltInDayTag.digestion => t('tag_digestion'),
      BuiltInDayTag.stressed => t('tag_stressed'),
      BuiltInDayTag.focused => t('tag_focused'),
      BuiltInDayTag.energized => t('tag_energized'),
      BuiltInDayTag.calm => t('tag_calm'),
      BuiltInDayTag.social => t('tag_social'),
      BuiltInDayTag.travel => t('tag_travel'),
      BuiltInDayTag.outdoors => t('tag_outdoors'),
    };
  }

  String analyticsRangeLabel(AnalyticsRange range) => switch (range) {
        AnalyticsRange.week => t('analytics_range_week'),
        AnalyticsRange.month => t('analytics_range_month'),
        AnalyticsRange.quarter => t('analytics_range_90d'),
        AnalyticsRange.year => t('analytics_range_year'),
      };

  String genderLabel(UserGender gender) => switch (gender) {
        UserGender.preferNotToSay => t('gender_prefer_not_to_say'),
        UserGender.female => t('gender_female'),
        UserGender.male => t('gender_male'),
        UserGender.other => t('gender_other'),
      };

  String adultBmiCategoryLabel(AdultBmiCategory category) => switch (category) {
        AdultBmiCategory.underweight => t('bmi_cat_underweight'),
        AdultBmiCategory.normal => t('bmi_cat_normal'),
        AdultBmiCategory.overweight => t('bmi_cat_overweight'),
        AdultBmiCategory.obesity1 => t('bmi_cat_obesity_1'),
        AdultBmiCategory.obesity2 => t('bmi_cat_obesity_2'),
        AdultBmiCategory.obesity3 => t('bmi_cat_obesity_3'),
      };
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      const ['en', 'sk', 'de'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) =>
      false;
}

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
