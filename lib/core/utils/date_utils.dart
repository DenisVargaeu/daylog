import 'package:intl/intl.dart';

/// Utilities for date normalization, storage keys, and display formatting.
///
/// Journal entries are keyed by local calendar date (`YYYY-MM-DD`) so a user's
/// daily record always matches their local day regardless of timezone shifts.
abstract final class DaylogDateUtils {
  static final DateFormat _keyFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _fullDayFormat = DateFormat('EEEE, MMM d');
  static final DateFormat _fullDayYearFormat = DateFormat('EEEE, MMM d, y');
  static final DateFormat _shortDateFormat = DateFormat('MMM d');
  static final DateFormat _shortDateYearFormat = DateFormat('MMM d, y');
  static final DateFormat _monthYearFormat = DateFormat('MMMM y');
  static final DateFormat _weekdayShortFormat = DateFormat('EEE');

  /// Normalizes a [DateTime] to local midnight.
  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Today's date at local midnight.
  static DateTime today() => dateOnly(DateTime.now());

  /// Formats a [DateTime] into the canonical `YYYY-MM-DD` database key.
  static String toDateKey(DateTime date) => _keyFormat.format(dateOnly(date));

  /// Parses a canonical `YYYY-MM-DD` key into a local midnight [DateTime].
  /// Returns `null` if malformed.
  static DateTime? tryParseDateKey(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final parsed = DateTime(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      return null;
    }
    return parsed;
  }

  /// Parses a canonical `YYYY-MM-DD` key into local midnight [DateTime].
  static DateTime parseDateKey(String key) {
    final parsed = tryParseDateKey(key);
    if (parsed == null) {
      throw FormatException('Invalid Daylog date key: "$key"');
    }
    return parsed;
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool isToday(DateTime date) => isSameDay(date, today());

  static bool isYesterday(DateTime date) =>
      isSameDay(date, today().subtract(const Duration(days: 1)));

  static bool isFutureDay(DateTime date) => dateOnly(date).isAfter(today());

  /// Friendly relative + formatted date label, e.g. "Today · Thu, Dec 10".
  static String formatFriendlyDate(DateTime date) {
    final normalized = dateOnly(date);
    final now = today();
    if (isSameDay(normalized, now)) {
      return 'Today · ${_shortDateFormat.format(normalized)}';
    }
    if (isSameDay(normalized, now.subtract(const Duration(days: 1)))) {
      return 'Yesterday · ${_shortDateFormat.format(normalized)}';
    }
    if (normalized.year == now.year) {
      return _fullDayFormat.format(normalized);
    }
    return _fullDayYearFormat.format(normalized);
  }

  static String formatHeaderDate(DateTime date) {
    final normalized = dateOnly(date);
    if (normalized.year == today().year) {
      return _fullDayFormat.format(normalized);
    }
    return _fullDayYearFormat.format(normalized);
  }

  static String formatShortDate(DateTime date) {
    final normalized = dateOnly(date);
    if (normalized.year == today().year) {
      return _shortDateFormat.format(normalized);
    }
    return _shortDateYearFormat.format(normalized);
  }

  static String formatMonthYear(DateTime date) =>
      _monthYearFormat.format(DateTime(date.year, date.month, 1));

  static String formatWeekdayShort(DateTime date) =>
      _weekdayShortFormat.format(date);

  /// Returns an inclusive list of calendar dates from [start] to [end].
  static List<DateTime> daysInRange(DateTime start, DateTime end) {
    final s = dateOnly(start);
    final e = dateOnly(end);
    if (e.isBefore(s)) return const [];
    final days = <DateTime>[];
    var cursor = s;
    while (!cursor.isAfter(e)) {
      days.add(cursor);
      cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
    }
    return days;
  }

  /// Generates the calendar cells for [month] starting on Monday (ISO week).
  /// Leading/trailing null entries pad the first and last weeks cleanly.
  static List<DateTime?> buildMonthGrid(DateTime month) {
    final firstOfMonth = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leadingBlanks = firstOfMonth.weekday - 1; // Monday = 1 -> 0 blanks

    final cells = <DateTime?>[
      for (var i = 0; i < leadingBlanks; i++) null,
      for (var d = 1; d <= daysInMonth; d++)
        DateTime(month.year, month.month, d),
    ];

    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return cells;
  }

  /// Greeting appropriate for the current local hour.
  static String greetingForHour(int hour) {
    if (hour < 5) return 'Good late night';
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}
