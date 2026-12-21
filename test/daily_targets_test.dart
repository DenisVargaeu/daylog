import 'package:daylog/core/l10n/app_localizations.dart';
import 'package:daylog/features/settings/data/preferences_repository.dart';
import 'package:daylog/features/settings/presentation/daily_targets_sheet.dart';
import 'package:daylog/shared/models/user_preferences.dart';
import 'package:daylog/shared/widgets/daily_target_rings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Personal Daily Targets & Concentric Rings', () {
    test('PreferencesNotifier persists and clamps daily targets cleanly',
        () async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final repo = PreferencesRepository(sp);
      final notifier = PreferencesNotifier(repo);

      expect(notifier.state.dailyTargetsEnabled, isTrue);
      expect(notifier.state.targetHydrationMl, 2000);
      expect(notifier.state.targetSleepMinutes, 480);
      expect(notifier.state.targetActivityMinutes, 30);

      await notifier.setDailyTargets(
        enabled: true,
        hydrationMl: 2800,
        sleepMinutes: 450,
        activityMinutes: 45,
      );

      final reloaded = PreferencesRepository(sp).load();
      expect(reloaded.dailyTargetsEnabled, isTrue);
      expect(reloaded.targetHydrationMl, 2800);
      expect(reloaded.targetSleepMinutes, 450);
      expect(reloaded.targetActivityMinutes, 45);

      await notifier.setDailyTargetsEnabled(false);
      expect(PreferencesRepository(sp).load().dailyTargetsEnabled, isFalse);

      await notifier.resetDailyTargets();
      final afterReset = PreferencesRepository(sp).load();
      expect(afterReset.targetHydrationMl, 2000);
      expect(afterReset.targetSleepMinutes, 480);
      expect(afterReset.targetActivityMinutes, 30);
    });

    testWidgets(
      'DailyTargetsRingsSection renders 3 concentric rings and counts closed targets accurately',
      (tester) async {
        const prefs = UserPreferences(
          targetHydrationMl: 2000,
          targetSleepMinutes: 480,
          targetActivityMinutes: 30,
        );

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
              body: Builder(
                builder: (context) {
                  final rings = buildDailyTargetRings(
                    context: context,
                    prefs: prefs,
                    hydrationMl: 2200, // 110% -> closed
                    sleepMinutes: 480, // 100% -> closed
                    activityMinutes: 15, // 50% -> open
                  );
                  return DailyTargetsRingsSection(
                    title: 'Daily rings',
                    rings: rings,
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ConcentricProgressRings), findsOneWidget);
        expect(find.text('2/3'), findsOneWidget);
        expect(find.text('110%'), findsOneWidget);
        expect(find.text('100%'), findsOneWidget);
        expect(find.text('50%'), findsOneWidget);
      },
    );

    testWidgets(
      'buildDailyTargetRings never invents zeroes when metrics are unlogged',
      (tester) async {
        const prefs = UserPreferences();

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
              body: Builder(
                builder: (context) {
                  final rings = buildDailyTargetRings(
                    context: context,
                    prefs: prefs,
                    hydrationMl: null,
                    sleepMinutes: null,
                    activityMinutes: null,
                  );
                  expect(rings.every((r) => !r.isLogged), isTrue);
                  expect(rings.every((r) => r.clampedProgress == 0.0), isTrue);
                  return DailyTargetsRingsSection(
                    title: 'Daily rings',
                    rings: rings,
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('0/3'), findsOneWidget);
        expect(find.text('—'), findsNWidgets(3));
      },
    );

    testWidgets(
      'DailyTargetsSheet toggles targets visibility and saves preferences',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final sp = await SharedPreferences.getInstance();

        late WidgetRef capturedRef;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(sp)],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: Consumer(
                builder: (context, ref, _) {
                  capturedRef = ref;
                  return Scaffold(
                    body: Center(
                      child: ElevatedButton(
                        onPressed: () => DailyTargetsSheet.show(context),
                        child: const Text('Open targets'),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        await tester.tap(find.text('Open targets'));
        await tester.pumpAndSettle();

        expect(find.text('Personal daily targets'), findsOneWidget);
        expect(find.text('Show daily target rings'), findsOneWidget);

        await tester.tap(find.text('Show daily target rings'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Save'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        expect(
          capturedRef.read(userPreferencesProvider).dailyTargetsEnabled,
          isFalse,
        );
      },
    );
  });
}
