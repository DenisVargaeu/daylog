import 'package:daylog/core/l10n/app_localizations.dart';
import 'package:daylog/core/theme/app_theme.dart';
import 'package:daylog/features/settings/data/preferences_repository.dart';
import 'package:daylog/features/settings/presentation/theme_picker_widgets.dart';
import 'package:daylog/shared/models/user_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Custom Color Themes & AMOLED Dark Mode', () {
    test('builds distinct primary colors for all 8 handcrafted palettes', () {
      expect(AppColorTheme.values.length, 8);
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

    test(
      'applies corner style, layout density, and high-contrast borders to DaylogVisualStyle',
      () {
        final crisp = AppTheme.build(
          brightness: Brightness.light,
          cornerStyle: AppCornerStyle.compact,
          layoutDensity: AppLayoutDensity.compact,
          highContrastBorders: true,
        );
        final ext = crisp.extension<DaylogVisualStyle>();
        expect(ext, isNotNull);
        expect(ext!.containerRadius, AppCornerStyle.compact.containerRadius);
        expect(ext.compactDensity, isTrue);
        expect(ext.highContrastBorders, isTrue);
        expect(crisp.visualDensity, VisualDensity.compact);
      },
    );

    test(
      'PreferencesNotifier persists corner style, text scale, density, and crisp outlines',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final repo = PreferencesRepository(prefs);
        final notifier = PreferencesNotifier(repo);

        await notifier.setCornerStyle(AppCornerStyle.soft);
        await notifier.setTextScale(AppTextScale.comfortable);
        await notifier.setLayoutDensity(AppLayoutDensity.compact);
        await notifier.setHighContrastBorders(true);

        final reloaded = repo.load();
        expect(reloaded.cornerStyle, AppCornerStyle.soft);
        expect(reloaded.textScale, AppTextScale.comfortable);
        expect(reloaded.layoutDensity, AppLayoutDensity.compact);
        expect(reloaded.highContrastBorders, isTrue);
      },
    );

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

    testWidgets(
      'ThemePalettePicker paints non-zero circular swatches and notifies on tap',
      (tester) async {
        AppColorTheme? picked;

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: ThemePalettePicker(
                  selectedTheme: AppColorTheme.forest,
                  isDynamicColorActive: false,
                  onSelectTheme: (theme) => picked = theme,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // All 6 palette swatch CustomPaints must have a real visible size (> 30px)
        final swatchPaints = find.descendant(
          of: find.byType(ThemePalettePicker),
          matching: find.byType(CustomPaint),
        );
        final paintedSwatches = tester
            .widgetList<CustomPaint>(swatchPaints)
            .where((w) => w.painter != null)
            .toList();
        expect(paintedSwatches.length, AppColorTheme.values.length);

        for (final element in swatchPaints.evaluate()) {
          final widget = element.widget as CustomPaint;
          if (widget.painter == null) continue;
          final renderBox = element.renderObject! as RenderBox;
          expect(renderBox.size.width, greaterThanOrEqualTo(30));
          expect(renderBox.size.height, greaterThanOrEqualTo(30));
        }

        // Tapping Indigo fires onSelectTheme with AppColorTheme.indigo
        await tester.tap(find.text('Indigo'));
        await tester.pump();
        expect(picked, AppColorTheme.indigo);
      },
    );
  });
}
