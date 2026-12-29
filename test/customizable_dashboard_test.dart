import 'package:daylog/app/daylog_app.dart';
import 'package:daylog/core/database/app_database.dart';
import 'package:daylog/core/database/database_provider.dart';
import 'package:daylog/features/settings/data/preferences_repository.dart';
import 'package:daylog/shared/models/user_preferences.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
  });

  group('Customizable Dashboard preferences persistence', () {
    test('defaults to all sections visible and 4 core stats', () async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final repo = PreferencesRepository(sp);
      final loaded = repo.load();

      expect(loaded.dashboardSectionOrder, DashboardSectionId.values);
      expect(loaded.hiddenDashboardSections, isEmpty);
      expect(loaded.dashboardStats, UserPreferences.defaultDashboardStats);
      expect(loaded.isDashboardCustomized, isFalse);
    });

    test('persists section visibility, order, stat selection, and presets',
        () async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final repo = PreferencesRepository(sp);
      final notifier = PreferencesNotifier(repo);

      await notifier.setDashboardSectionVisible(
        DashboardSectionId.highlights,
        false,
      );
      await notifier.reorderDashboardSections(0, 2);
      await notifier.toggleDashboardStat(DashboardStatId.weight, true);
      await notifier.toggleDashboardStat(DashboardStatId.steps, true);
      await notifier.toggleDashboardStat(DashboardStatId.energy, false);

      final reloaded = repo.load();
      expect(
        reloaded.isDashboardSectionVisible(DashboardSectionId.highlights),
        isFalse,
      );
      expect(
        reloaded.dashboardSectionOrder.indexOf(DashboardSectionId.todaySummary),
        2,
      );
      expect(reloaded.dashboardStats, contains(DashboardStatId.weight));
      expect(reloaded.dashboardStats, contains(DashboardStatId.steps));
      expect(reloaded.dashboardStats, isNot(contains(DashboardStatId.energy)));
      expect(reloaded.isDashboardCustomized, isTrue);

      await notifier.applyDashboardPreset(DashboardPreset.minimal);
      final minimal = repo.load();
      expect(minimal.dashboardStats, const [
        DashboardStatId.mood,
        DashboardStatId.sleep,
        DashboardStatId.water,
      ]);
      expect(
        minimal.isDashboardSectionVisible(DashboardSectionId.dailyRings),
        isFalse,
      );

      await notifier.resetDashboardLayout();
      final reset = repo.load();
      expect(reset.isDashboardCustomized, isFalse);
      expect(reset.hiddenDashboardSections, isEmpty);
      expect(reset.dashboardSectionOrder, DashboardSectionId.values);
      expect(reset.dashboardStats, UserPreferences.defaultDashboardStats);
    });

    test('sanitizes partial or duplicate saved section orders cleanly',
        () async {
      SharedPreferences.setMockInitialValues({
        'daylog_dashboard_section_order': [
          'recent_entries',
          'unknown_section',
          'recent_entries',
          'today_stats',
        ],
      });
      final sp = await SharedPreferences.getInstance();
      final loaded = PreferencesRepository(sp).load();

      expect(
          loaded.dashboardSectionOrder.first, DashboardSectionId.recentEntries);
      expect(loaded.dashboardSectionOrder[1], DashboardSectionId.todayStats);
      expect(
        loaded.dashboardSectionOrder.length,
        DashboardSectionId.values.length,
      );
      expect(
        loaded.dashboardSectionOrder.toSet().length,
        DashboardSectionId.values.length,
      );
    });
  });

  testWidgets(
      'opens Customize Dashboard sheet from Home, selects stats, and applies preset',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'daylog_setup_completed': true});
    final sp = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const DaylogApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Daily rings are visible by default on Home
    expect(find.text('Daily rings'), findsOneWidget);

    // Open Customize Dashboard sheet from the Home header icon
    await tester.tap(find.byIcon(Icons.dashboard_customize_outlined).first);
    await tester.pumpAndSettle();

    expect(find.text('Customize dashboard'), findsAtLeastNWidgets(1));
    expect(find.text('Quick presets'), findsOneWidget);
    expect(find.text('Today\'s stats'), findsOneWidget);

    // Add "Weight" and "Habits" stats to Today's stats grid
    await tester.tap(find.widgetWithText(FilterChip, 'Weight'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Habits'));
    await tester.pumpAndSettle();
    expect(find.text('6 / 10'), findsOneWidget);

    // Apply "Minimal" preset (hides Daily rings)
    await tester.tap(find.widgetWithText(ActionChip, 'Minimal'));
    await tester.pumpAndSettle();
    expect(find.text('3 / 10'), findsOneWidget);

    // Close sheet and verify Home reflects the Minimal preset
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Daily rings'), findsNothing);
    expect(find.text('Mood'), findsOneWidget);
    expect(find.text('Sleep'), findsOneWidget);
    expect(find.text('Hydration'), findsOneWidget);

    // Reopen sheet and restore default layout
    await tester.tap(find.byIcon(Icons.dashboard_customize_outlined).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Daily rings'), findsOneWidget);

    // Dispose cleanly before closing in-memory Drift DB
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => db.close());
    await tester.pump(const Duration(milliseconds: 50));
  });
}
