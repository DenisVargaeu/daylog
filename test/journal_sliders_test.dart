import 'package:daylog/core/l10n/app_localizations.dart';
import 'package:daylog/features/journal/data/journal_repository.dart';
import 'package:daylog/features/journal/presentation/widgets/body_measurements_section.dart';
import 'package:daylog/features/journal/presentation/widgets/hydration_picker_section.dart';
import 'package:daylog/shared/models/daily_record.dart';
import 'package:daylog/shared/models/user_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    ),
  );
}

void main() {
  group('Journal Expressive Sliders (Hydration, Weight & Height)', () {
    test(
        'previousBodyMeasurementsForDate picks the latest weight and height strictly prior to selected date',
        () {
      final now = DateTime.now();
      final records = [
        DailyRecord(
          dateKey: '2026-12-16',
          weightKg: 71.0,
          createdAt: now,
          updatedAt: now,
        ),
        DailyRecord(
          dateKey: '2026-12-15',
          weightKg: 72.4,
          createdAt: now,
          updatedAt: now,
        ),
        DailyRecord(
          dateKey: '2026-12-12',
          weightKg: 73.0,
          heightCm: 178.0,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      // On 2026-12-16, previous weight comes from 2026-12-15 (72.4 kg)
      // and previous height comes from 2026-12-12 (178.0 cm).
      final prevFor16 = previousBodyMeasurementsForDate(records, '2026-12-16');
      expect(prevFor16.previousWeight?.weightKg, 72.4);
      expect(prevFor16.previousWeight?.dateKey, '2026-12-15');
      expect(prevFor16.previousHeight?.heightCm, 178.0);
      expect(prevFor16.previousHeight?.dateKey, '2026-12-12');

      // On 2026-12-17 (next day), previous weight updates to 2026-12-16 (71.0 kg).
      final prevFor17 = previousBodyMeasurementsForDate(records, '2026-12-17');
      expect(prevFor17.previousWeight?.weightKg, 71.0);
      expect(prevFor17.previousWeight?.dateKey, '2026-12-16');
      expect(prevFor17.previousHeight?.heightCm, 178.0);
    });

    testWidgets(
        'HydrationSectionEditor activates slider on quick-add and adjusts cleanly',
        (tester) async {
      int? hydrationMl;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return _wrap(
              HydrationSectionEditor(
                hydrationMl: hydrationMl,
                unit: HydrationUnit.ml,
                onHydrationChanged: (v) => setState(() => hydrationMl = v),
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      // Initially shows empty state + quick add chips, no active Slider yet
      expect(find.text('Water not logged yet'), findsOneWidget);
      expect(find.byType(Slider), findsNothing);

      // Tapping +250 ml logs 250 ml and reveals the expressive Slider
      await tester.tap(find.text('250 ml'));
      await tester.pumpAndSettle();
      expect(hydrationMl, 250);
      expect(find.byType(Slider), findsOneWidget);

      // Tapping 2.0 L preset sets 2000 ml
      await tester.tap(find.text('2.0 L'));
      await tester.pumpAndSettle();
      expect(hydrationMl, 2000);
    });

    testWidgets(
        'BodyMeasurementsSectionEditor defaults sliders to previous-day weight and height without inventing a log',
        (tester) async {
      double? loggedWeight;
      double? loggedHeight;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return _wrap(
              BodyMeasurementsSectionEditor(
                expanded: true,
                onToggleExpanded: () {},
                weightKg: loggedWeight,
                heightCm: loggedHeight,
                previousWeight: (weightKg: 72.4, dateKey: '2026-12-15'),
                previousHeight: (heightCm: 178.0, dateKey: '2026-12-12'),
                weightUnit: WeightUnit.kg,
                heightUnit: HeightUnit.cm,
                onWeightChanged: (v) => setState(() => loggedWeight = v),
                onHeightChanged: (v) => setState(() => loggedHeight = v),
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      // Both sliders are visible and positioned at the previous logged values!
      final sliders = tester.widgetList<Slider>(find.byType(Slider)).toList();
      expect(sliders.length, 2);
      expect(sliders[0].value, closeTo(72.4, 0.01));
      expect(sliders[1].value, closeTo(178.0, 0.01));

      // Neither value is falsely recorded until the user interacts
      expect(loggedWeight, isNull);
      expect(loggedHeight, isNull);

      // One tap on "Log 72.4 kg" logs yesterday's exact weight for today
      await tester.tap(find.text('Log 72.4 kg'));
      await tester.pumpAndSettle();
      expect(loggedWeight, closeTo(72.4, 0.01));

      // Stepping height +1 cm from previous default 178 cm logs 179.0 cm
      await tester.tap(find.byTooltip('+1 cm'));
      await tester.pumpAndSettle();
      expect(loggedHeight, closeTo(179.0, 0.01));

      // Tapping height display opens exact height dialog and closes cleanly
      // without disposing TextEditingController mid-animation
      await tester.tap(find.text('179 cm'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '181');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(loggedHeight, closeTo(181.0, 0.01));
    });
  });
}
