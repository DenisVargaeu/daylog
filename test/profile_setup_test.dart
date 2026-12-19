import 'package:daylog/app/daylog_app.dart';
import 'package:daylog/core/database/app_database.dart';
import 'package:daylog/core/database/database_provider.dart';
import 'package:daylog/features/settings/data/preferences_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'onboarding saves optional name and gender locally and greets user on Home',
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

      // Move from Step 1 (Welcome & Language) to Step 2 (Profile)
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('About you (optional)'), findsOneWidget);

      // Enter optional name and pick gender
      await tester.enterText(find.byType(TextField), 'Anna');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Female'));
      await tester.pumpAndSettle();

      expect(prefs.getString('daylog_user_name'), 'Anna');
      expect(prefs.getString('daylog_user_gender'), 'female');

      // Skip straight to Home and verify personalized greeting
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Anna'), findsOneWidget);

      // Update profile in Settings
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

      await tester.scrollUntilVisible(
        find.text('Profile (name & gender)'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(find.text('Profile (name & gender)'));
      await tester.pumpAndSettle();
      expect(find.text('Anna · Female'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(() => db.close());
      await tester.pump(const Duration(milliseconds: 50));
    },
  );
}
