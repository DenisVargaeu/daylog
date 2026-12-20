import 'package:daylog/core/l10n/app_localizations.dart';
import 'package:daylog/core/utils/unit_converter.dart';
import 'package:daylog/features/journal/presentation/widgets/body_measurements_section.dart';
import 'package:daylog/shared/models/daily_record.dart';
import 'package:daylog/shared/models/user_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BMI calculation', () {
    test('computes BMI accurately when both weight and height are provided',
        () {
      final bmi = UnitConverter.calculateBmi(weightKg: 70.0, heightCm: 175.0);
      expect(bmi, isNotNull);
      expect(bmi!, closeTo(22.857, 0.01));
      expect(UnitConverter.formatBmi(bmi), '22.9');
    });

    test('returns null when weight or height is missing or non-positive', () {
      expect(
        UnitConverter.calculateBmi(weightKg: null, heightCm: 175.0),
        isNull,
      );
      expect(
        UnitConverter.calculateBmi(weightKg: 70.0, heightCm: null),
        isNull,
      );
      expect(
        UnitConverter.calculateBmi(weightKg: 0, heightCm: 175.0),
        isNull,
      );
      expect(
        UnitConverter.calculateBmi(weightKg: 70.0, heightCm: 0),
        isNull,
      );
    });

    test('DailyRecord.bmi exposes computed BMI only when both fields exist',
        () {
      final now = DateTime(2026, 12, 20);
      final withBoth = DailyRecord(
        dateKey: '2026-12-20',
        weightKg: 80.0,
        heightCm: 200.0,
        createdAt: now,
        updatedAt: now,
      );
      expect(withBoth.bmi, closeTo(20.0, 0.001));

      final weightOnly = DailyRecord(
        dateKey: '2026-12-20',
        weightKg: 80.0,
        createdAt: now,
        updatedAt: now,
      );
      expect(weightOnly.bmi, isNull);
    });

    test('maps all 6 adult reference BMI ranges accurately at boundaries', () {
      expect(
          UnitConverter.adultBmiCategory(18.4), AdultBmiCategory.underweight);
      expect(UnitConverter.adultBmiCategory(18.5), AdultBmiCategory.normal);
      expect(UnitConverter.adultBmiCategory(24.9), AdultBmiCategory.normal);
      expect(UnitConverter.adultBmiCategory(25.0), AdultBmiCategory.overweight);
      expect(UnitConverter.adultBmiCategory(29.9), AdultBmiCategory.overweight);
      expect(UnitConverter.adultBmiCategory(30.0), AdultBmiCategory.obesity1);
      expect(UnitConverter.adultBmiCategory(34.9), AdultBmiCategory.obesity1);
      expect(UnitConverter.adultBmiCategory(35.0), AdultBmiCategory.obesity2);
      expect(UnitConverter.adultBmiCategory(39.9), AdultBmiCategory.obesity2);
      expect(UnitConverter.adultBmiCategory(40.0), AdultBmiCategory.obesity3);
      expect(UnitConverter.adultBmiCategory(46.2), AdultBmiCategory.obesity3);
    });
  });

  group('BodyMeasurementsSectionEditor BMI display', () {
    Widget wrap(Widget child) {
      return MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(body: SingleChildScrollView(child: child)),
      );
    }

    testWidgets(
      'displays BMI and non-medical disclaimer when both weight and height are set',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          wrap(
            BodyMeasurementsSectionEditor(
              expanded: true,
              onToggleExpanded: () {},
              weightKg: 70.0,
              heightCm: 175.0,
              previousWeight: null,
              previousHeight: null,
              weightUnit: WeightUnit.kg,
              heightUnit: HeightUnit.cm,
              onWeightChanged: (_) {},
              onHeightChanged: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('BMI (Body Mass Index)'), findsOneWidget);
        expect(find.text('22.9 kg/m²'), findsOneWidget);
        expect(find.text('Normal weight (18.5 – 24.9)'), findsOneWidget);
        expect(find.text('Adults only · approx.'), findsOneWidget);
        expect(
          find.textContaining('adults only'),
          findsOneWidget,
        );
        expect(
          find.textContaining('not medical information'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'hides BMI when either weight or height is not logged',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          wrap(
            BodyMeasurementsSectionEditor(
              expanded: true,
              onToggleExpanded: () {},
              weightKg: 70.0,
              heightCm: null,
              previousWeight: null,
              previousHeight: (heightCm: 175.0, dateKey: '2026-12-19'),
              weightUnit: WeightUnit.kg,
              heightUnit: HeightUnit.cm,
              onWeightChanged: (_) {},
              onHeightChanged: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('BMI (Body Mass Index)'), findsNothing);
      },
    );
  });
}
