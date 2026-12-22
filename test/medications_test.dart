import 'package:daylog/app/daylog_app.dart';
import 'package:daylog/core/database/app_database.dart' hide MedicationItem;
import 'package:daylog/core/database/database_provider.dart';
import 'package:daylog/core/l10n/app_localizations.dart';
import 'package:daylog/features/journal/data/journal_repository.dart';
import 'package:daylog/features/medications/data/medication_reminder_service.dart';
import 'package:daylog/features/settings/data/backup_service.dart';
import 'package:daylog/features/settings/data/preferences_repository.dart';
import 'package:daylog/shared/models/medication_item.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('MedicationItem scheduling & temporary courses', () {
    test('respects weekday schedule and calculates 20-min pre-dose trigger',
        () {
      // Monday-only morning + evening medication with 20 min lead time
      final med = MedicationItem(
        id: 1,
        name: 'Vitamin D',
        dosage: '1000 IU',
        scheduleTimes: const ['08:00', '20:00'],
        daysOfWeek: const {DateTime.monday},
        reminderEnabled: true,
        reminderMinutesBefore: 20,
        createdAt: DateTime(2026, 12, 1),
      );

      // 2026-12-21 is a Monday, 2026-12-22 is a Tuesday
      expect(med.isScheduledForDate(DateTime(2026, 12, 21)), isTrue);
      expect(med.isScheduledForDate(DateTime(2026, 12, 22)), isFalse);

      // Sunday evening -> next morning slot triggers Monday at 07:40 (20 min before 08:00)
      final nextMorning = med.nextTriggerForSlot(
        '08:00',
        DateTime(2026, 12, 20, 22, 0),
      );
      expect(nextMorning, DateTime(2026, 12, 21, 7, 40));

      // Monday 07:50 -> evening slot triggers Monday at 19:40
      final nextEvening = med.nextTriggerForSlot(
        '20:00',
        DateTime(2026, 12, 21, 7, 50),
      );
      expect(nextEvening, DateTime(2026, 12, 21, 19, 40));
    });

    test(
        'temporary course is active only within date window and auto-completes',
        () {
      final antibiotic = MedicationItem(
        id: 2,
        name: 'Amoxicillin',
        dosage: '500 mg',
        scheduleTimes: const ['08:00', '20:00'],
        daysOfWeek: MedicationItem.allWeekdays,
        reminderEnabled: true,
        reminderMinutesBefore: 20,
        isTemporary: true,
        startDateKey: '2026-12-15',
        endDateKey: '2026-12-21',
        createdAt: DateTime(2026, 12, 15),
      );

      expect(antibiotic.isScheduledForDate(DateTime(2026, 12, 14)), isFalse);
      expect(antibiotic.isScheduledForDate(DateTime(2026, 12, 15)), isTrue);
      expect(antibiotic.isScheduledForDate(DateTime(2026, 12, 21)), isTrue);
      expect(antibiotic.isScheduledForDate(DateTime(2026, 12, 22)), isFalse);

      expect(antibiotic.isCourseCompleted(DateTime(2026, 12, 21)), isFalse);
      expect(antibiotic.isCourseCompleted(DateTime(2026, 12, 22)), isTrue);

      final progress = antibiotic.temporaryCourseProgress(
        DateTime(2026, 12, 17),
      );
      expect(progress, isNotNull);
      expect(progress!.currentDay, 3);
      expect(progress.totalDays, 7);

      // No reminder trigger after temporary course ends
      expect(
        antibiotic.nextTriggerForSlot('08:00', DateTime(2026, 12, 22, 6, 0)),
        isNull,
      );
    });

    test('builds localized Android reminder sync payload cleanly', () {
      final med = MedicationItem(
        id: 3,
        name: 'Magnesium',
        dosage: '400 mg',
        scheduleTimes: const ['20:00'],
        daysOfWeek: const {1, 3, 5},
        reminderEnabled: true,
        reminderMinutesBefore: 20,
        isTemporary: true,
        startDateKey: '2026-12-19',
        endDateKey: '2026-12-25',
        createdAt: DateTime(2026, 12, 19),
      );
      final payload = MedicationReminderService.buildSyncPayload(
        [med],
        l10n: const AppLocalizations(Locale('sk')),
      );
      final items = payload['items'] as List<dynamic>;
      expect(items.length, 1);
      final first = items.first as Map<String, dynamic>;
      expect(first['name'], 'Magnesium');
      expect(first['reminderMinutesBefore'], 20);
      expect(first['isTemporary'], isTrue);
      expect(first['endDateKey'], '2026-12-25');
      expect(first['bodyTemplateLead'], 'O {min} min ({time})');
    });
  });

  group('Medications SQLite persistence & JSON v4 backup', () {
    test(
        'creates medications, toggles independent dose slots, and round-trips JSON v4',
        () async {
      final db = AppDatabase(NativeDatabase.memory());
      final repo = JournalRepository(db);
      final backup = BackupService(db, repo);

      final medId = await repo.createMedication(
        name: 'Antibiotic',
        dosage: '500 mg',
        scheduleTimes: const ['08:00', '20:00'],
        daysOfWeek: MedicationItem.allWeekdays,
        reminderEnabled: true,
        reminderMinutesBefore: 20,
        isTemporary: true,
        startDateKey: '2026-12-19',
        endDateKey: '2026-12-25',
        notes: 'With food',
      );

      final meds = await repo.getAllMedications();
      expect(meds.length, 1);
      final med = meds.first;
      expect(med.id, medId);
      expect(med.isTemporary, isTrue);
      expect(med.reminderMinutesBefore, 20);

      // Mark morning dose taken, leave evening unmarked
      final takenMorning = await repo.toggleMedicationDose(
        '2026-12-19',
        med,
        '08:00',
      );
      expect(takenMorning, isTrue);

      final record = await repo.getRecordByDateKey('2026-12-19');
      expect(record?.medicationLogs.length, 1);
      expect(record?.medicationLogs.first.scheduledTime, '08:00');

      // JSON backup round-trip into a fresh DB
      final jsonText = await backup.buildJsonExport();
      final parsed = backup.parseJsonExport(jsonText);
      expect(parsed.schemaVersion, BackupService.currentExportVersion);
      expect(parsed.medications.length, 1);
      expect(parsed.medications.first.isTemporary, isTrue);
      expect(parsed.medications.first.reminderMinutesBefore, 20);

      final db2 = AppDatabase(NativeDatabase.memory());
      final repo2 = JournalRepository(db2);
      final backup2 = BackupService(db2, repo2);
      await backup2.applyJsonImport(parsed, replaceExisting: true);

      final restoredMeds = await repo2.getAllMedications();
      expect(restoredMeds.length, 1);
      expect(restoredMeds.first.name, 'Antibiotic');
      expect(restoredMeds.first.endDateKey, '2026-12-25');

      final restoredRecord = await repo2.getRecordByDateKey('2026-12-19');
      expect(restoredRecord?.medicationLogs.length, 1);
      expect(restoredRecord?.medicationLogs.first.scheduledTime, '08:00');

      await db.close();
      await db2.close();
    });
  });

  group('Medications UI flow', () {
    testWidgets(
      'opens Medications from More, adds a temporary course with 20-min reminder, and checks off a dose',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(
            {'daylog_setup_completed': true});
        final prefs = await SharedPreferences.getInstance();
        final db = AppDatabase(NativeDatabase.memory());
        final syncedPayloads = <String>[];
        const reminderChannel =
            MethodChannel('com.daylog.daylog/med_reminders');
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          reminderChannel,
          (MethodCall call) async {
            if (call.method == 'hasNotificationPermission' ||
                call.method == 'requestNotificationPermission') {
              return true;
            }
            if (call.method == 'syncReminders') {
              syncedPayloads.add(call.arguments as String);
              return true;
            }
            return null;
          },
        );
        addTearDown(() {
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            reminderChannel,
            null,
          );
        });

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

        // Navigate More -> Medications & supplements
        await tester.tap(find.text('More'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Medications & supplements'));
        await tester.pumpAndSettle();

        expect(find.text('No medications or supplements yet'), findsOneWidget);

        // Open editor sheet
        await tester.tap(find.text('Add medication or supplement'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).first,
          'Vitamin C',
        );
        await tester.pumpAndSettle();

        // Enable Temporary course toggle (defaults to 7 days)
        await tester.ensureVisible(find.text('Temporary course'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Temporary course'));
        await tester.pumpAndSettle();

        // Default reminder is 20 min before
        await tester.ensureVisible(find.text('Notify 20 min before dose'));
        expect(find.text('Notify 20 min before dose'), findsOneWidget);

        // Save
        await tester.ensureVisible(find.text('Save'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        // Native offline reminder scheduler was notified
        expect(syncedPayloads, isNotEmpty);

        // Verify appears in Today's schedule & Active temporary courses
        expect(find.text("Today's schedule"), findsOneWidget);
        expect(find.text('0/1 taken today'), findsOneWidget);
        expect(find.text('Active temporary courses'), findsOneWidget);

        // Check off today's dose
        await tester.tap(find.text('Vitamin C').first);
        await tester.pumpAndSettle();
        expect(find.text('1/1 taken today'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
        await tester.runAsync(() => db.close());
        await tester.pump(const Duration(milliseconds: 50));
      },
    );
  });
}
