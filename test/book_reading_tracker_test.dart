import 'package:daylog/core/database/app_database.dart';
import 'package:daylog/core/utils/date_utils.dart';
import 'package:daylog/features/analytics/domain/analytics_calculator.dart';
import 'package:daylog/features/analytics/domain/reading_analytics.dart';
import 'package:daylog/features/journal/data/journal_repository.dart';
import 'package:daylog/features/settings/data/backup_service.dart';
import 'package:daylog/shared/models/book_item.dart';
import 'package:daylog/shared/models/daily_record.dart';
import 'package:drift/native.dart';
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
  });
}
