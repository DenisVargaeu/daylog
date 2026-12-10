import 'package:daylog/core/utils/date_utils.dart';
import 'package:daylog/core/utils/unit_converter.dart';
import 'package:daylog/core/utils/validators.dart';
import 'package:daylog/shared/models/user_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UnitConverter', () {
    test('converts kg to lb and back accurately', () {
      final lb = UnitConverter.kgToLb(70.0);
      expect(lb, closeTo(154.32, 0.05));
      expect(UnitConverter.lbToKg(lb), closeTo(70.0, 0.001));
      expect(UnitConverter.formatWeight(70.0, WeightUnit.kg), '70.0 kg');
    });

    test('converts cm to feet/inches and back accurately', () {
      final fi = UnitConverter.cmToFeetInches(175.0);
      expect(fi.feet, 5);
      expect(fi.inches, closeTo(8.9, 0.1));
      final cm = UnitConverter.feetInchesToCm(fi.feet, fi.inches);
      expect(cm, closeTo(175.0, 0.5));
      expect(UnitConverter.formatHeight(175.0, HeightUnit.cm), '175 cm');
    });

    test('formats hydration in ml/L and fl oz', () {
      expect(UnitConverter.formatHydration(750, HydrationUnit.ml), '750 ml');
      expect(UnitConverter.formatHydration(2000, HydrationUnit.ml), '2.0 L');
      expect(
        UnitConverter.formatHydration(500, HydrationUnit.flOz),
        contains('fl oz'),
      );
    });

    test('formats sleep and activity durations cleanly', () {
      expect(UnitConverter.formatSleepDuration(450), '7h 30m');
      expect(UnitConverter.formatSleepDuration(480), '8h');
      expect(UnitConverter.formatSleepDuration(45), '45m');
      expect(UnitConverter.formatActivityDuration(35), '35 min');
      expect(UnitConverter.formatActivityDuration(90), '1h 30m');
    });
  });

  group('DaylogValidators', () {
    test('allows blank values for optional fields', () {
      expect(DaylogValidators.validateWeightInput('', WeightUnit.kg), isNull);
      expect(DaylogValidators.validateHeightCmInput(''), isNull);
      expect(DaylogValidators.validateHeightFeetInchesInput('', ''), isNull);
      expect(
        DaylogValidators.validateHydrationInput('', HydrationUnit.ml),
        isNull,
      );
    });

    test('rejects out-of-range numeric values', () {
      expect(
        DaylogValidators.validateWeightInput('-5', WeightUnit.kg),
        isNotNull,
      );
      expect(
        DaylogValidators.validateWeightInput('600', WeightUnit.kg),
        isNotNull,
      );
      expect(DaylogValidators.validateHeightCmInput('30'), isNotNull);
      expect(
        DaylogValidators.validateHydrationInput('20000', HydrationUnit.ml),
        isNotNull,
      );
      expect(DaylogValidators.validateActivityDuration('0'), isNotNull);
      expect(DaylogValidators.validateHabitName('   '), isNotNull);
    });

    test('accepts valid values', () {
      expect(
        DaylogValidators.validateWeightInput('72.5', WeightUnit.kg),
        isNull,
      );
      expect(DaylogValidators.validateHeightCmInput('178'), isNull);
      expect(
        DaylogValidators.validateHydrationInput('2200', HydrationUnit.ml),
        isNull,
      );
      expect(DaylogValidators.validateActivityDuration('45'), isNull);
      expect(DaylogValidators.validateHabitName('Evening walk'), isNull);
    });
  });

  group('DaylogDateUtils', () {
    test('parses valid keys and rejects invalid calendar dates', () {
      expect(
        DaylogDateUtils.tryParseDateKey('2026-12-10'),
        DateTime(2026, 12, 10),
      );
      expect(DaylogDateUtils.tryParseDateKey('2026-02-30'), isNull);
      expect(DaylogDateUtils.tryParseDateKey('not-a-date'), isNull);
    });

    test('builds complete 7-column month grids', () {
      final grid = DaylogDateUtils.buildMonthGrid(DateTime(2026, 12, 1));
      expect(grid.length % 7, 0);
      final nonNullDays = grid.whereType<DateTime>().toList();
      expect(nonNullDays.length, 31);
      expect(nonNullDays.first, DateTime(2026, 12, 1));
      expect(nonNullDays.last, DateTime(2026, 12, 31));
    });
  });
}
