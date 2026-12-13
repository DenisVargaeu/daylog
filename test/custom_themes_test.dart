import 'package:daylog/core/theme/app_theme.dart';
import 'package:daylog/features/settings/data/preferences_repository.dart';
import 'package:daylog/shared/models/user_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Custom Color Themes & AMOLED Dark Mode', () {
    test('builds distinct primary colors for all 6 handcrafted palettes', () {
      final primaries = <Color>{};
      for (final palette in AppColorTheme.values) {
        final light = AppTheme.build(
          brightness: Brightness.light,
          colorTheme: palette,
        );
        primaries.add(light.colorScheme.primary);
      }
      expect(primaries.length, AppColorTheme.values.length);
    });

    test('applies pure black surfaces only in dark mode when amoledDark is on',
        () {
      final regularDark = AppTheme.build(
        brightness: Brightness.dark,
        colorTheme: AppColorTheme.ocean,
        amoledDark: false,
      );
      final amoledDark = AppTheme.build(
        brightness: Brightness.dark,
        colorTheme: AppColorTheme.ocean,
        amoledDark: true,
      );
      final lightWithAmoledFlag = AppTheme.build(
        brightness: Brightness.light,
        colorTheme: AppColorTheme.ocean,
        amoledDark: true,
      );

      expect(regularDark.colorScheme.surface, isNot(const Color(0xFF000000)));
      expect(amoledDark.colorScheme.surface, const Color(0xFF000000));
      expect(amoledDark.scaffoldBackgroundColor, const Color(0xFF000000));
      expect(
        lightWithAmoledFlag.colorScheme.surface,
        isNot(const Color(0xFF000000)),
      );
    });

    test(
        'PreferencesNotifier persists custom palette, turns off Monet, and saves AMOLED flag',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = PreferencesRepository(prefs);
      final notifier = PreferencesNotifier(repo);

      expect(notifier.state.colorTheme, AppColorTheme.forest);
      expect(notifier.state.useDynamicColor, isTrue);
      expect(notifier.state.amoledDark, isFalse);

      await notifier.selectColorTheme(AppColorTheme.terracotta);
      expect(notifier.state.colorTheme, AppColorTheme.terracotta);
      expect(notifier.state.useDynamicColor, isFalse);
      expect(prefs.getString('daylog_color_theme'), 'terracotta');
      expect(prefs.getBool('daylog_use_dynamic_color'), isFalse);

      await notifier.setAmoledDark(true);
      expect(notifier.state.amoledDark, isTrue);
      expect(prefs.getBool('daylog_amoled_dark'), isTrue);

      // Reload from SharedPreferences to verify full round-trip persistence
      final reloaded = repo.load();
      expect(reloaded.colorTheme, AppColorTheme.terracotta);
      expect(reloaded.useDynamicColor, isFalse);
      expect(reloaded.amoledDark, isTrue);
    });
  });
}
