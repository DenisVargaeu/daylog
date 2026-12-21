import 'package:daylog/core/database/app_database.dart';
import 'package:daylog/core/l10n/app_localizations.dart';
import 'package:daylog/core/utils/date_utils.dart';
import 'package:daylog/features/analytics/domain/analytics_calculator.dart';
import 'package:daylog/features/analytics/domain/reading_analytics.dart';
import 'package:daylog/features/analytics/presentation/widgets/reading_analytics_section.dart';
import 'package:daylog/features/journal/data/journal_repository.dart';
import 'package:daylog/features/journal/presentation/widgets/reading_journal_section.dart';
import 'package:daylog/features/settings/data/backup_service.dart';
import 'package:daylog/shared/models/book_item.dart';
import 'package:daylog/shared/models/daily_record.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Book Reading Tracker', () {
    late AppDatabase db;
    late JournalRepository repo;
    late BackupService backup;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = JournalRepository(db);
      backup = BackupService(db, repo);
    });

    tearDown(() async {
      await db.close();
    });

    test('creates books, logs daily pages, and hydrates DailyRecord cleanly',
        () async {
      final bookId = await repo.createBook(
        title: 'Atomic Habits',
        totalPages: 320,
      );
      final books = await repo.getAllBooks();
      expect(books.length, 1);
      expect(books.first.title, 'Atomic Habits');
      expect(books.first.totalPages, 320);

      final today = DaylogDateUtils.today();
      final yesterday = today.subtract(const Duration(days: 1));
      final now = DateTime.now();

      await repo.saveRecord(
        DailyRecord(
          dateKey: DaylogDateUtils.toDateKey(yesterday),
          readingLogs: [
            BookReadingLogItem(
              bookId: bookId,
              bookTitle: 'Atomic Habits',
              totalPages: 320,
              pageNumber: 40,
            ),
          ],
          createdAt: now,
          updatedAt: now,
        ),
      );

      await repo.saveRecord(
        DailyRecord(
          dateKey: DaylogDateUtils.toDateKey(today),
          readingLogs: [
            BookReadingLogItem(
              bookId: bookId,
              bookTitle: 'Atomic Habits',
              totalPages: 320,
              pageNumber: 95,
            ),
          ],
          createdAt: now,
          updatedAt: now,
        ),
      );

      final loadedToday =
          await repo.getRecordByDateKey(DaylogDateUtils.toDateKey(today));
      expect(loadedToday, isNotNull);
      expect(loadedToday!.readingLogs.length, 1);
      expect(loadedToday.readingLogs.first.pageNumber, 95);
      expect(loadedToday.readingLogs.first.progressPercent, 30);
      expect(loadedToday.readingLogs.first.remainingPages, 225);
      expect(loadedToday.readingLogs.first.isCompleted, isFalse);
    });

    test(
        'ReadingAnalyticsCalculator computes page deltas and preserves missing-day gaps',
        () {
      final today = DaylogDateUtils.today();
      final d1 = today.subtract(const Duration(days: 4));
      final d2 = today.subtract(const Duration(days: 2));
      final now = DateTime.now();

      final book = BookItem(
        id: 1,
        title: 'The Hobbit',
        totalPages: 300,
        isArchived: false,
        createdAt: now,
      );

      final records = [
        DailyRecord(
          dateKey: DaylogDateUtils.toDateKey(today),
          readingLogs: const [
            BookReadingLogItem(
              bookId: 1,
              bookTitle: 'The Hobbit',
              totalPages: 300,
              pageNumber: 150,
            ),
          ],
          createdAt: now,
          updatedAt: now,
        ),
        DailyRecord(
          dateKey: DaylogDateUtils.toDateKey(d2),
          readingLogs: const [
            BookReadingLogItem(
              bookId: 1,
              bookTitle: 'The Hobbit',
              totalPages: 300,
              pageNumber: 90,
            ),
          ],
          createdAt: now,
          updatedAt: now,
        ),
        DailyRecord(
          dateKey: DaylogDateUtils.toDateKey(d1),
          readingLogs: const [
            BookReadingLogItem(
              bookId: 1,
              bookTitle: 'The Hobbit',
              totalPages: 300,
              pageNumber: 30,
            ),
          ],
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final analytics = AnalyticsCalculator.compute(
        allRecords: records,
        activeHabits: const [],
        range: AnalyticsRange.week,
        periodOffset: 0,
      );
      final reading = ReadingAnalyticsCalculator.compute(
        allRecords: records,
        allBooks: [book],
        analyticsSnapshot: analytics,
      );

      expect(reading.totalBooksCount, 1);
      expect(reading.completedBooksCount, 0);
      expect(reading.readingDaysInRange, 3);
      // 30 (from 0) + 60 (30->90) + 60 (90->150) = 150 pages total
      expect(reading.totalPagesReadInRange, 150);

      final stat = reading.bookStats.first;
      expect(stat.currentPage, 150);
      expect(stat.progressPercent, 50);
      expect(stat.remainingPages, 150);
      expect(stat.pagesReadInRange, 150);

      // 7-day window has 3 logged days and 4 unlogged days (which MUST be null, never 0)
      final nonNullBuckets =
          reading.buckets.where((b) => b.pagesRead != null).toList();
      final nullBuckets =
          reading.buckets.where((b) => b.pagesRead == null).toList();
      expect(nonNullBuckets.length, 3);
      expect(nullBuckets.length, 4);
    });

    test('JSON v3 backup export and import round-trips books and reading logs',
        () async {
      final bookId = await repo.createBook(title: 'Dune', totalPages: 688);
      final dateKey = DaylogDateUtils.toDateKey(DaylogDateUtils.today());
      final now = DateTime.now();

      await repo.saveRecord(
        DailyRecord(
          dateKey: dateKey,
          readingLogs: [
            BookReadingLogItem(
              bookId: bookId,
              bookTitle: 'Dune',
              totalPages: 688,
              pageNumber: 210,
            ),
          ],
          createdAt: now,
          updatedAt: now,
        ),
      );

      final json = await backup.buildJsonExport();
      final parsed = backup.parseJsonExport(json);
      expect(parsed.schemaVersion, BackupService.currentExportVersion);
      expect(parsed.books.length, 1);
      expect(parsed.books.first.title, 'Dune');
      expect(parsed.readingByRecordDate[dateKey]?.first.pageNumber, 210);

      // Import into a fresh in-memory database and verify full restoration
      final freshDb = AppDatabase(NativeDatabase.memory());
      final freshRepo = JournalRepository(freshDb);
      final freshBackup = BackupService(freshDb, freshRepo);
      try {
        await freshBackup.applyJsonImport(parsed, replaceExisting: true);
        final restoredBooks = await freshRepo.getAllBooks();
        expect(restoredBooks.length, 1);
        expect(restoredBooks.first.title, 'Dune');
        expect(restoredBooks.first.totalPages, 688);

        final restoredRecord = await freshRepo.getRecordByDateKey(dateKey);
        expect(restoredRecord, isNotNull);
        expect(restoredRecord!.readingLogs.length, 1);
        expect(restoredRecord.readingLogs.first.pageNumber, 210);
      } finally {
        await freshDb.close();
      }
    });

    testWidgets(
      'ReadingAnalyticsSection collapses books beyond 3 into expandable drawer',
      (tester) async {
        final now = DateTime.now();
        final books = [
          for (var i = 1; i <= 5; i++)
            BookItem(
              id: i,
              title: 'Book #$i',
              totalPages: 200,
              isArchived: false,
              createdAt: now,
            ),
        ];

        final analytics = AnalyticsCalculator.compute(
          allRecords: const [],
          activeHabits: const [],
          range: AnalyticsRange.week,
          periodOffset: 0,
        );
        final snapshot = ReadingAnalyticsCalculator.compute(
          allRecords: const [],
          allBooks: books,
          analyticsSnapshot: analytics,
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
              body: SingleChildScrollView(
                child: ReadingAnalyticsSection(readingSnapshot: snapshot),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // First 3 books shown directly; books 4 & 5 tucked in drawer
        expect(find.text('Show 2 more books'), findsOneWidget);
        expect(find.text('Hide extra books'), findsNothing);

        await tester.ensureVisible(find.text('Show 2 more books'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Show 2 more books'));
        await tester.pumpAndSettle();

        expect(find.text('Hide extra books'), findsOneWidget);
        expect(find.text('Book #4'), findsWidgets);
        expect(find.text('Book #5'), findsWidgets);

        await tester.tap(find.text('Hide extra books'));
        await tester.pumpAndSettle();

        expect(find.text('Show 2 more books'), findsOneWidget);
      },
    );

    testWidgets(
      'ReadingJournalSection shows active books first and collapses beyond 3',
      (tester) async {
        final now = DateTime.now();
        final books = [
          for (var i = 1; i <= 5; i++)
            BookItem(
              id: i,
              title: 'Journal Book #$i',
              totalPages: 200,
              isArchived: false,
              createdAt: now,
            ),
        ];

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
              body: SingleChildScrollView(
                child: ReadingJournalSection(
                  books: books,
                  todayLogs: const [],
                  latestPageByBook: const {
                    1: 200, // finished
                    2: 200, // finished
                    3: 200, // finished
                    4: 90, // actively reading -> should float to top!
                    5: 10, // actively reading -> should float to top!
                  },
                  onAddBook: () {},
                  onEditBook: (_) {},
                  onArchiveBook: (_) {},
                  onDeleteBook: (_) {},
                  onLogPage: (_, __) {},
                  onClearTodayLog: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Active unfinished books float into the top 3 visible cards
        expect(find.text('Journal Book #4'), findsOneWidget);
        expect(find.text('Journal Book #5'), findsOneWidget);
        expect(find.text('Show 2 more books'), findsOneWidget);
        expect(find.text('Journal Book #3'), findsNothing);

        await tester.ensureVisible(find.text('Show 2 more books'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Show 2 more books'));
        await tester.pumpAndSettle();

        expect(find.text('Hide extra books'), findsOneWidget);
        expect(find.text('Journal Book #3'), findsOneWidget);
      },
    );
  });
}
