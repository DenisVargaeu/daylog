import 'package:flutter/foundation.dart';

import '../../../core/utils/date_utils.dart';
import '../../../shared/models/book_item.dart';
import '../../../shared/models/daily_record.dart';
import 'analytics_calculator.dart';

/// A single bucket point for reading analytics (day for week/month/90D, month for year).
///
/// `pagesRead` is `null` when no reading progress was logged in this bucket
/// (missing data is never fabricated as zero).
@immutable
class ReadingBucket {
  const ReadingBucket({
    required this.index,
    required this.label,
    required this.tooltipLabel,
    this.pagesRead,
  });

  final int index;
  final String label;
  final String tooltipLabel;
  final int? pagesRead;
}

/// Progress metrics for a single tracked book.
@immutable
class BookProgressStat {
  const BookProgressStat({
    required this.book,
    required this.currentPage,
    required this.pagesReadInRange,
    required this.daysLoggedInRange,
    required this.lastLoggedDateKey,
    required this.pageByBucketIndex,
  });

  final BookItem book;
  final int currentPage;
  final int pagesReadInRange;
  final int daysLoggedInRange;
  final String? lastLoggedDateKey;

  /// Sparse map of `bucketIndex -> highest logged page number` in the range.
  final Map<int, int> pageByBucketIndex;

  double get progressFraction => book.totalPages <= 0
      ? 0.0
      : (currentPage / book.totalPages).clamp(0.0, 1.0);

  int get progressPercent => (progressFraction * 100).round();

  int get remainingPages =>
      (book.totalPages - currentPage).clamp(0, book.totalPages);

  bool get isCompleted => book.totalPages > 0 && currentPage >= book.totalPages;
}

/// Complete reading progress snapshot aligned with an [AnalyticsSnapshot] window.
@immutable
class ReadingAnalyticsSnapshot {
  const ReadingAnalyticsSnapshot({
    required this.bookStats,
    required this.buckets,
    required this.totalPagesReadInRange,
    required this.readingDaysInRange,
    required this.completedBooksCount,
    required this.totalBooksCount,
  });

  final List<BookProgressStat> bookStats;
  final List<ReadingBucket> buckets;
  final int totalPagesReadInRange;
  final int readingDaysInRange;
  final int completedBooksCount;
  final int totalBooksCount;

  bool get hasBooks => totalBooksCount > 0;
  bool get hasLogsInRange => readingDaysInRange > 0;
}

/// Pure calculator for Book Reading Progress analytics.
///
/// Calculates real page deltas between consecutive chronological logs for each
/// book so pages-read-per-day reflects genuine forward reading progress without
/// ever inventing zeroes for unlogged days.
abstract final class ReadingAnalyticsCalculator {
  static ReadingAnalyticsSnapshot compute({
    required List<DailyRecord> allRecords,
    required List<BookItem> allBooks,
    required AnalyticsSnapshot analyticsSnapshot,
  }) {
    if (allBooks.isEmpty) {
      return ReadingAnalyticsSnapshot(
        bookStats: const [],
        buckets: [
          for (final b in analyticsSnapshot.buckets)
            ReadingBucket(
              index: b.index,
              label: b.label,
              tooltipLabel: b.tooltipLabel,
            ),
        ],
        totalPagesReadInRange: 0,
        readingDaysInRange: 0,
        completedBooksCount: 0,
        totalBooksCount: 0,
      );
    }

    // Sort all records chronologically (oldest -> newest) so page deltas work accurately.
    final sortedRecords = List<DailyRecord>.from(allRecords)
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));

    final startKey = DaylogDateUtils.toDateKey(analyticsSnapshot.startDate);
    final endKey = DaylogDateUtils.toDateKey(analyticsSnapshot.endDate);
    final isYear = analyticsSnapshot.range == AnalyticsRange.year;
    final startDate = DaylogDateUtils.dateOnly(analyticsSnapshot.startDate);

    int? bucketIndexForDate(DateTime date) {
      if (isYear) {
        final monthsDiff =
            (date.year - startDate.year) * 12 + (date.month - startDate.month);
        if (monthsDiff < 0 || monthsDiff >= analyticsSnapshot.buckets.length) {
          return null;
        }
        return monthsDiff;
      } else {
        final daysDiff =
            DaylogDateUtils.dateOnly(date).difference(startDate).inDays;
        if (daysDiff < 0 || daysDiff >= analyticsSnapshot.buckets.length) {
          return null;
        }
        return daysDiff;
      }
    }

    // Per-book tracking across full history so deltas on the first day of a
    // selected window still compare against the previous known page.
    final lastPageByBook = <int, int>{};
    final latestDateKeyByBook = <int, String>{};
    final pagesInRangeByBook = <int, int>{};
    final daysInRangeByBook = <int, int>{};
    final curveByBook = <int, Map<int, int>>{};

    final pagesByBucket = <int, int>{};
    final readingDateKeysInRange = <String>{};

    for (final record in sortedRecords) {
      if (record.readingLogs.isEmpty) continue;
      final inRange = record.dateKey.compareTo(startKey) >= 0 &&
          record.dateKey.compareTo(endKey) <= 0;
      final bucketIdx = inRange ? bucketIndexForDate(record.date) : null;

      for (final log in record.readingLogs) {
        final prevPage = lastPageByBook[log.bookId] ?? 0;
        final delta = log.pageNumber > prevPage ? log.pageNumber - prevPage : 0;

        lastPageByBook[log.bookId] = log.pageNumber;
        latestDateKeyByBook[log.bookId] = record.dateKey;

        if (inRange) {
          readingDateKeysInRange.add(record.dateKey);
          pagesInRangeByBook[log.bookId] =
              (pagesInRangeByBook[log.bookId] ?? 0) + delta;
          daysInRangeByBook[log.bookId] =
              (daysInRangeByBook[log.bookId] ?? 0) + 1;

          if (bucketIdx != null) {
            pagesByBucket[bucketIdx] = (pagesByBucket[bucketIdx] ?? 0) + delta;
            final bookCurve = curveByBook.putIfAbsent(log.bookId, () => {});
            final existingBucketPage = bookCurve[bucketIdx];
            if (existingBucketPage == null ||
                log.pageNumber > existingBucketPage) {
              bookCurve[bucketIdx] = log.pageNumber;
            }
          }
        }
      }
    }

    final stats = <BookProgressStat>[
      for (final book in allBooks)
        BookProgressStat(
          book: book,
          currentPage: lastPageByBook[book.id] ?? 0,
          pagesReadInRange: pagesInRangeByBook[book.id] ?? 0,
          daysLoggedInRange: daysInRangeByBook[book.id] ?? 0,
          lastLoggedDateKey: latestDateKeyByBook[book.id],
          pageByBucketIndex: Map.unmodifiable(
            curveByBook[book.id] ?? const <int, int>{},
          ),
        ),
    ];

    // Sort active unfinished books with recent progress first, then completed, then archived.
    stats.sort((a, b) {
      if (a.book.isArchived != b.book.isArchived) {
        return a.book.isArchived ? 1 : -1;
      }
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      final aDate = a.lastLoggedDateKey ?? '';
      final bDate = b.lastLoggedDateKey ?? '';
      return bDate.compareTo(aDate);
    });

    final totalPagesReadInRange =
        pagesInRangeByBook.values.fold(0, (sum, v) => sum + v);
    final completedBooksCount = stats.where((s) => s.isCompleted).length;

    final buckets = [
      for (final b in analyticsSnapshot.buckets)
        ReadingBucket(
          index: b.index,
          label: b.label,
          tooltipLabel: b.tooltipLabel,
          pagesRead: pagesByBucket.containsKey(b.index)
              ? pagesByBucket[b.index]
              : null,
        ),
    ];

    return ReadingAnalyticsSnapshot(
      bookStats: stats,
      buckets: buckets,
      totalPagesReadInRange: totalPagesReadInRange,
      readingDaysInRange: readingDateKeysInRange.length,
      completedBooksCount: completedBooksCount,
      totalBooksCount: stats.length,
    );
  }
}
