import 'package:daylog/app/daylog_app.dart';
import 'package:daylog/core/database/app_database.dart';
import 'package:daylog/core/database/database_provider.dart';
import 'package:daylog/core/version/app_version.dart';
import 'package:daylog/features/settings/data/preferences_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('navigates all 5 Daylog sections and saves a journal entry',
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

    // Home renders empty state cleanly
    expect(find.text('Your journal starts here'), findsOneWidget);

    // Navigate to Journal tab
    await tester.tap(find.text('Journal'));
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
    expect(find.text('Logged today'), findsOneWidget);

    // Navigate to Ideas tab and verify activity suggestions screen renders
    await tester.tap(find.text('Ideas'));
    await tester.pumpAndSettle();
    expect(find.text('Activity ideas'), findsOneWidget);

    // Navigate to History tab
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Calendar'), findsOneWidget);

    // Navigate to Analytics tab and scroll to Mood overview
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

    // Navigate to Settings tab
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
    expect(find.text('Step 1 of 4'), findsOneWidget);

    // Step 2: Look & units
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Make it yours'), findsOneWidget);
    expect(find.text('Step 2 of 4'), findsOneWidget);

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

    // Step 3: Activity ideas
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Activity ideas'), findsOneWidget);
    expect(find.text('Step 3 of 4'), findsOneWidget);

    await tester.tap(find.text('Extra active'));
    await tester.pumpAndSettle();

    // Step 4: Starter habits
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Pick your daily habits'), findsOneWidget);
    expect(find.text('Step 4 of 4'), findsOneWidget);

    // Finish onboarding -> lands on Home and persists preferences
    await tester.tap(find.text('Start journaling'));
    await tester.pumpAndSettle();
    expect(find.text('Your journal starts here'), findsOneWidget);
    expect(prefs.getBool('daylog_setup_completed'), isTrue);
    expect(prefs.getString('daylog_hydration_unit'), 'flOz');
    expect(prefs.getString('daylog_suggestion_mode'), 'extra');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => db.close());
    await tester.pump(const Duration(milliseconds: 50));
  });
}
