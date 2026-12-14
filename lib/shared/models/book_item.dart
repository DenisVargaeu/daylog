import 'package:flutter/foundation.dart';

/// A book tracked by the user in Daylog (title + total page count).
@immutable
class BookItem {
  const BookItem({
    required this.id,
    required this.title,
    required this.totalPages,
    required this.isArchived,
    required this.createdAt,
  });

  final int id;
  final String title;
  final int totalPages;
  final bool isArchived;
  final DateTime createdAt;

  BookItem copyWith({
    int? id,
    String? title,
    int? totalPages,
    bool? isArchived,
    DateTime? createdAt,
  }) {
    return BookItem(
      id: id ?? this.id,
      title: title ?? this.title,
      totalPages: totalPages ?? this.totalPages,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is BookItem &&
            id == other.id &&
            title == other.title &&
            totalPages == other.totalPages &&
            isArchived == other.isArchived;
  }

  @override
  int get hashCode => Object.hash(id, title, totalPages, isArchived);
}

/// A daily reading progress snapshot recording which page the user reached
/// in a specific book on a given day.
@immutable
class BookReadingLogItem {
  const BookReadingLogItem({
    this.id,
    required this.bookId,
    required this.bookTitle,
    required this.totalPages,
    required this.pageNumber,
  });

  final int? id;
  final int bookId;
  final String bookTitle;
  final int totalPages;
  final int pageNumber;

  double get progressFraction =>
      totalPages <= 0 ? 0.0 : (pageNumber / totalPages).clamp(0.0, 1.0);

  int get progressPercent => (progressFraction * 100).round();

  int get remainingPages => (totalPages - pageNumber).clamp(0, totalPages);

  bool get isCompleted => totalPages > 0 && pageNumber >= totalPages;

  BookReadingLogItem copyWith({
    int? id,
    int? bookId,
    String? bookTitle,
    int? totalPages,
    int? pageNumber,
  }) {
    return BookReadingLogItem(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      bookTitle: bookTitle ?? this.bookTitle,
      totalPages: totalPages ?? this.totalPages,
      pageNumber: pageNumber ?? this.pageNumber,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is BookReadingLogItem &&
            id == other.id &&
            bookId == other.bookId &&
            bookTitle == other.bookTitle &&
            totalPages == other.totalPages &&
            pageNumber == other.pageNumber;
  }

  @override
  int get hashCode =>
      Object.hash(id, bookId, bookTitle, totalPages, pageNumber);
}
