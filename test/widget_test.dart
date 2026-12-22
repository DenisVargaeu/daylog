import 'package:daylog/app/daylog_app.dart';
import 'package:daylog/core/database/app_database.dart';
import 'package:daylog/core/database/database_provider.dart';
import 'package:daylog/core/version/app_version.dart';
import 'package:daylog/features/security/data/app_lock_service.dart';
import 'package:daylog/features/settings/data/preferences_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
      'navigates 5-slot center-plus navbar, More hub screens, and saves a journal entry',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'daylog_setup_completed': true});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const DaylogApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Bottom navigation bar has Home, History, center + (Add to journal), Analytics, More
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Add to journal'), findsOneWidget);
    expect(find.text('Analytics'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);

    // Home renders daily target rings and empty state cleanly
    expect(find.text('Daily rings'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Your journal starts here'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Your journal starts here'), findsOneWidget);

    // Navigate to Journal via center "+" (Add to journal) button
    await tester.tap(find.text('Add to journal'));
    await tester.pumpAndSettle();
    expect(find.text('Daily journal'), findsOneWidget);

    // Select a mood ("Great") and save the entry
    await tester.tap(find.text('Great'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save entry'));
    await tester.pumpAndSettle();

    // Return to Home and verify today's log status updated from SQLite
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Logged today'), findsAtLeastNWidgets(1));

    // Navigate to History directly from the bottom bar
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Calendar'), findsOneWidget);

    // Navigate to Analytics tab directly from the bottom bar and scroll to Mood overview
    await tester.tap(find.text('Analytics'));
    await tester.pumpAndSettle();
    final verticalScrollable = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(
      find.text('Mood overview'),
      300,
      scrollable: verticalScrollable.last,
    );
    expect(find.text('Mood overview'), findsOneWidget);

    // Open More hub -> Activity ideas
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Activity ideas'));
    await tester.pumpAndSettle();
    expect(find.text('Activity ideas'), findsOneWidget);

    // Return to More root -> open Settings
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Settings'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Dynamic color'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Export journal (JSON)'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Export journal (JSON)'), findsOneWidget);

    // Open About Daylog screen and verify creator attribution
    await tester.scrollUntilVisible(
      find.text('About Daylog'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('About Daylog'));
    await tester.pumpAndSettle();
    expect(
      find.text('Version ${AppVersionInfo.fallbackVersion}'),
      findsOneWidget,
    );
    expect(find.text('Made by Denis Varga'), findsOneWidget);
    expect(find.text('denisvarga.eu'), findsOneWidget);

    // Dispose widget tree cleanly and drain Drift's stream cleanup timers before closing DB.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => db.close());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('first-time setup guide configures preferences and lands on Home',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const DaylogApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Step 1: Welcome
    expect(find.text('Welcome to Daylog'), findsOneWidget);
    expect(find.text('Step 1 of 7'), findsOneWidget);

    // Step 2: Profile (optional)
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('About you (optional)'), findsOneWidget);
    expect(find.text('Step 2 of 7'), findsOneWidget);

    // Step 3: Look & units
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Make it yours'), findsOneWidget);
    expect(find.text('Step 3 of 7'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('fl oz'),
      200,
      scrollable: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ),
    );
    await tester.ensureVisible(find.text('fl oz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('fl oz'));
    await tester.pumpAndSettle();

    // Step 4: Daily targets & rings
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Set your daily rings'), findsOneWidget);
    expect(find.text('Step 4 of 7'), findsOneWidget);

    // Step 5: Activity ideas
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Activity ideas'), findsOneWidget);
    expect(find.text('Step 5 of 7'), findsOneWidget);

    await tester.tap(find.text('Extra active'));
    await tester.pumpAndSettle();

    // Step 6: Starter habits
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Pick your daily habits'), findsOneWidget);
    expect(find.text('Step 6 of 7'), findsOneWidget);

    // Step 7: Optional permissions
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Optional permissions'), findsOneWidget);
    expect(find.text('Step 7 of 7'), findsOneWidget);

    // Finish onboarding -> lands on Home and persists preferences
    await tester.tap(find.text('Start journaling'));
    await tester.pumpAndSettle();
    expect(find.text('Daily rings'), findsOneWidget);
    expect(prefs.getBool('daylog_setup_completed'), isTrue);
    expect(prefs.getString('daylog_hydration_unit'), 'flOz');
    expect(prefs.getString('daylog_suggestion_mode'), 'extra');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => db.close());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets(
      'first-time setup defaults to English and switches live to Slovak and German',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const DaylogApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Defaults to English on fresh start
    expect(find.text('Welcome to Daylog'), findsOneWidget);
    expect(find.text('Step 1 of 7'), findsOneWidget);

    // Switch live to Slovak in Step 1 (visible above the fold)
    await tester.tap(find.text('Slovenčina'));
    await tester.pumpAndSettle();

    expect(find.text('Vitajte v Daylogu'), findsOneWidget);
    expect(find.text('Krok 1 z 7'), findsOneWidget);
    expect(prefs.getString('daylog_language'), 'sk');

    // Skip to Home -> verify Slovak 4-tab navigation labels
    await tester.tap(find.text('Preskočiť'));
    await tester.pumpAndSettle();
    expect(find.text('Domov'), findsOneWidget);
    expect(find.text('Viac'), findsOneWidget);

    // Open More -> Settings and switch to German
    await tester.tap(find.text('Viac'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Nastavenia'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Nastavenia'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nastavenia'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deutsch'));
    await tester.pumpAndSettle();

    expect(find.text('Einstellungen'), findsAtLeastNWidgets(1));
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('Mehr'), findsOneWidget);
    expect(prefs.getString('daylog_language'), 'de');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => db.close());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('app lock blocks access until the correct 4-digit PIN is entered',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'daylog_setup_completed': true});
    final prefs = await SharedPreferences.getInstance();
    final lockService = AppLockService(prefs);
    await lockService.setPinAndEnable('1357');
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const DaylogApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Lock screen is shown above the app
    expect(find.text('Daylog is locked'), findsOneWidget);

    // Wrong PIN shows error and keeps app locked
    for (final digit in ['0', '0', '0', '0']) {
      await tester.tap(find.text(digit).last);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Incorrect PIN. Try again.'), findsOneWidget);
    expect(find.text('Daylog is locked'), findsOneWidget);

    // Correct PIN unlocks cleanly to Home
    for (final digit in ['1', '3', '5', '7']) {
      await tester.tap(find.text(digit).last);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Daylog is locked'), findsNothing);
    expect(find.text('Daily rings'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => db.close());
    await tester.pump(const Duration(milliseconds: 50));
  });
}
