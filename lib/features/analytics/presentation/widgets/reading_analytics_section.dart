import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/section_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/widgets/empty_state_view.dart';
import '../../../../shared/widgets/expressive_loading_screen.dart';
import '../../../../shared/widgets/expressive_section.dart';
import '../../../../shared/widgets/metric_pill.dart';
import '../../domain/reading_analytics.dart';

/// Material 3 Expressive reading progress cards and charts shown in Analytics.
class ReadingAnalyticsSection extends StatefulWidget {
  const ReadingAnalyticsSection({
    super.key,
    required this.readingSnapshot,
  });

  final ReadingAnalyticsSnapshot readingSnapshot;

  @override
  State<ReadingAnalyticsSection> createState() =>
      _ReadingAnalyticsSectionState();
}

class _ReadingAnalyticsSectionState extends State<ReadingAnalyticsSection> {
  static const int _collapsedBookLimit = 3;

  /// `null` = All books (pages read per day), non-null = specific book page curve.
  int? _selectedBookId;
  bool _booksExpanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final readingTone = SectionColors.reading(theme.brightness);
    final snap = widget.readingSnapshot;

    if (!snap.hasBooks) {
      return EmptyStateView(
        icon: Icons.menu_book_rounded,
        title: l10n.t('reading_analytics_no_books_title'),
        message: l10n.t('reading_analytics_no_books_body'),
        actionLabel: l10n.t('reading_add_first_book'),
        onAction: () => context.go('/journal'),
        compact: true,
      );
    }

    // Ensure selectedBookId still exists if a book was deleted.
    final selectedStat = _selectedBookId == null
        ? null
        : snap.bookStats.where((s) => s.book.id == _selectedBookId).firstOrNull;
    final visibleStats = snap.bookStats.take(_collapsedBookLimit).toList();
    final hiddenStats = snap.bookStats.length > _collapsedBookLimit
        ? snap.bookStats.sublist(_collapsedBookLimit)
        : const <BookProgressStat>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Flat 2-column summary strip separated by vertical hairline
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _ReadingSummaryTile(
                  icon: Icons.auto_stories_rounded,
                  value: snap.totalPagesReadInRange > 0
                      ? '+${snap.totalPagesReadInRange}'
                      : '—',
                  label: l10n.t('reading_analytics_pages_read'),
                  caption: snap.readingDaysInRange > 0
                      ? l10n.daysCount(snap.readingDaysInRange)
                      : l10n.t('common_not_logged'),
                  accentColor: readingTone.accent,
                  padding: const EdgeInsets.fromLTRB(0, 4, 14, 4),
                ),
              ),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: scheme.outlineVariant.withValues(alpha: 0.26),
              ),
              Expanded(
                child: _ReadingSummaryTile(
                  icon: Icons.menu_book_rounded,
                  value: '${snap.totalBooksCount}',
                  label: l10n.t('reading_analytics_books_progress'),
                  caption: l10n.tf('reading_analytics_finished_count', {
                    'done': snap.completedBooksCount,
                    'total': snap.totalBooksCount,
                  }),
                  accentColor: scheme.primary,
                  padding: const EdgeInsets.fromLTRB(14, 4, 0, 4),
                ),
              ),
            ],
          ),
        ),
        const FlatSectionDivider(height: 28),

        // 2. Book Progress Bars Section (flat on canvas)
        ExpressiveSurface(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ExpressiveIconBadge(
                    icon: Icons.menu_book_rounded,
                    backgroundColor: readingTone.container,
                    foregroundColor: readingTone.onContainer,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.t('reading_analytics_title'),
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          l10n.booksCount(snap.totalBooksCount),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => context.go('/journal'),
                    icon: const Icon(Icons.edit_note_rounded, size: 18),
                    label: Text(l10n.t('reading_log_today_cta')),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < visibleStats.length; i++) ...[
                if (i > 0) const SizedBox(height: 16),
                _BookProgressRow(
                  stat: visibleStats[i],
                  tone: readingTone,
                ),
              ],
              if (hiddenStats.isNotEmpty) ...[
                const SizedBox(height: 14),
                Material(
                  color: readingTone.container.withValues(alpha: 0.42),
                  borderRadius: BorderRadius.circular(14),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () =>
                        setState(() => _booksExpanded = !_booksExpanded),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.auto_stories_outlined,
                            size: 18,
                            color: readingTone.onContainer,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _booksExpanded
                                  ? l10n.t('reading_show_less_books')
                                  : l10n.tf('reading_show_more_books', {
                                      'n': hiddenStats.length,
                                    }),
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: readingTone.onContainer,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          AnimatedRotation(
                            turns: _booksExpanded ? 0.5 : 0.0,
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            child: Icon(
                              Icons.expand_more_rounded,
                              color: readingTone.onContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _booksExpanded
                      ? Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Column(
                            children: [
                              for (var i = 0; i < hiddenStats.length; i++) ...[
                                if (i > 0) const SizedBox(height: 16),
                                _BookProgressRow(
                                  stat: hiddenStats[i],
                                  tone: readingTone,
                                ),
                              ],
                            ],
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
        const FlatSectionDivider(height: 28),

        // 3. Reading Chart Section (flat on canvas)
        ExpressiveSurface(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ExpressiveIconBadge(
                    icon: selectedStat == null
                        ? Icons.bar_chart_rounded
                        : Icons.show_chart_rounded,
                    backgroundColor: readingTone.container,
                    foregroundColor: readingTone.onContainer,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selectedStat == null
                              ? l10n.t('reading_analytics_daily_pages')
                              : l10n.t('reading_analytics_book_curve'),
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          selectedStat == null
                              ? l10n.daysCount(snap.readingDaysInRange)
                              : selectedStat.book.title,
                          style: theme.textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Book filter chips
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        selected: selectedStat == null,
                        showCheckmark: false,
                        selectedColor: readingTone.container,
                        label: Text(l10n.t('reading_analytics_all_books')),
                        labelStyle: theme.textTheme.labelMedium?.copyWith(
                          color: selectedStat == null
                              ? readingTone.onContainer
                              : scheme.onSurface,
                        ),
                        onSelected: (_) =>
                            setState(() => _selectedBookId = null),
                      ),
                    ),
                    for (final stat in snap.bookStats)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          selected: selectedStat?.book.id == stat.book.id,
                          showCheckmark: false,
                          selectedColor: readingTone.container,
                          label: Text(
                            stat.book.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          labelStyle: theme.textTheme.labelMedium?.copyWith(
                            color: selectedStat?.book.id == stat.book.id
                                ? readingTone.onContainer
                                : scheme.onSurface,
                          ),
                          onSelected: (_) =>
                              setState(() => _selectedBookId = stat.book.id),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (selectedStat == null)
                _DailyPagesBarChart(
                  readingSnapshot: snap,
                  tone: readingTone,
                )
              else
                _BookCurveLineChart(
                  stat: selectedStat,
                  buckets: snap.buckets,
                  tone: readingTone,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReadingSummaryTile extends StatelessWidget {
  const _ReadingSummaryTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.caption,
    required this.accentColor,
    required this.padding,
  });

  final IconData icon;
  final String value;
  final String label;
  final String caption;
  final Color accentColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: accentColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppTypography.tabular(
              theme.textTheme.headlineSmall?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            caption,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _BookProgressRow extends StatelessWidget {
  const _BookProgressRow({
    required this.stat,
    required this.tone,
  });

  final BookProgressStat stat;
  final CategoryTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final doneTone = SectionColors.activity(theme.brightness);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                stat.book.title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: stat.isCompleted ? doneTone.container : tone.container,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                stat.isCompleted
                    ? l10n.t('reading_finished')
                    : '${stat.progressPercent}%',
                style: AppTypography.tabular(
                  theme.textTheme.labelSmall?.copyWith(
                    color: stat.isCompleted
                        ? doneTone.onContainer
                        : tone.onContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ExpressiveWavyProgress(
          value: stat.progressFraction,
          height: 11,
          activeColor: stat.isCompleted ? doneTone.accent : tone.accent,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            MetricPill(
              icon: Icons.bookmark_outline_rounded,
              label: l10n.tf('reading_page_of_total', {
                'page': stat.currentPage,
                'total': stat.book.totalPages,
              }),
              backgroundColor: tone.container.withValues(alpha: 0.65),
              foregroundColor: tone.onContainer,
            ),
            if (stat.pagesReadInRange > 0)
              MetricPill(
                icon: Icons.trending_up_rounded,
                label: l10n.tf('reading_analytics_in_period', {
                  'n': stat.pagesReadInRange,
                }),
              ),
            if (!stat.isCompleted)
              MetricPill(
                icon: Icons.hourglass_bottom_rounded,
                label: l10n.tf('reading_pages_left', {
                  'n': stat.remainingPages,
                }),
              ),
            if (stat.lastLoggedDateKey != null)
              MetricPill(
                icon: Icons.calendar_today_outlined,
                label: DaylogDateUtils.formatShortDate(
                  DaylogDateUtils.parseDateKey(stat.lastLoggedDateKey!),
                  locale: l10n.languageCode,
                ),
              ),
          ],
        ),
        if (stat.book.isArchived)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              l10n.t('reading_archive_book'),
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

class _DailyPagesBarChart extends StatelessWidget {
  const _DailyPagesBarChart({
    required this.readingSnapshot,
    required this.tone,
  });

  final ReadingAnalyticsSnapshot readingSnapshot;
  final CategoryTone tone;

  double _xInterval(int count) {
    if (count <= 7) return 1;
    if (count <= 12) return 2;
    if (count <= 31) return 5;
    return 15;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;

    if (!readingSnapshot.hasLogsInRange) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(
          l10n.t('reading_analytics_no_logs_period'),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      );
    }

    var maxPages = 20;
    for (final b in readingSnapshot.buckets) {
      if ((b.pagesRead ?? 0) > maxPages) {
        maxPages = b.pagesRead!;
      }
    }
    final maxY = ((maxPages / 10).ceil() * 10 + 10).toDouble();
    final interval = _xInterval(readingSnapshot.buckets.length);

    return SizedBox(
      height: 190,
      child: BarChart(
        BarChartData(
          minY: 0,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (_) => FlLine(
              color: scheme.outlineVariant.withValues(alpha: 0.35),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => scheme.inverseSurface,
              getTooltipItem: (group, _, rod, __) {
                final bucket = readingSnapshot.buckets[group.x];
                if (bucket.pagesRead == null) return null;
                return BarTooltipItem(
                  '${bucket.tooltipLabel}\n+${bucket.pagesRead} p.',
                  theme.textTheme.labelSmall!.copyWith(
                    color: scheme.onInverseSurface,
                    fontWeight: FontWeight.w600,
                  ),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 34,
                interval: maxY / 4,
                getTitlesWidget: (value, _) {
                  if (value == 0) return const SizedBox.shrink();
                  return Text(
                    '${value.toInt()}',
                    style: AppTypography.tabular(
                      theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (value, _) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= readingSnapshot.buckets.length) {
                    return const SizedBox.shrink();
                  }
                  if (idx % interval.toInt() != 0 &&
                      idx != readingSnapshot.buckets.length - 1) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      readingSnapshot.buckets[idx].label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontSize: 10,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (final b in readingSnapshot.buckets)
              BarChartGroupData(
                x: b.index,
                barRods: [
                  if (b.pagesRead != null && b.pagesRead! > 0)
                    BarChartRodData(
                      toY: b.pagesRead!.toDouble(),
                      color: tone.accent,
                      width: readingSnapshot.buckets.length <= 12 ? 16 : 6,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(6),
                      ),
                    )
                  else
                    BarChartRodData(
                      toY: 0,
                      color: Colors.transparent,
                      width: readingSnapshot.buckets.length <= 12 ? 16 : 6,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _BookCurveLineChart extends StatelessWidget {
  const _BookCurveLineChart({
    required this.stat,
    required this.buckets,
    required this.tone,
  });

  final BookProgressStat stat;
  final List<ReadingBucket> buckets;
  final CategoryTone tone;

  double _xInterval(int count) {
    if (count <= 7) return 1;
    if (count <= 12) return 2;
    if (count <= 31) return 5;
    return 15;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;

    if (stat.pageByBucketIndex.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(
          l10n.t('reading_analytics_no_logs_period'),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      );
    }

    final spots = <FlSpot>[];
    for (final b in buckets) {
      final page = stat.pageByBucketIndex[b.index];
      if (page == null) {
        spots.add(FlSpot.nullSpot);
      } else {
        spots.add(FlSpot(b.index.toDouble(), page.toDouble()));
      }
    }

    final maxY = math.max(10, stat.book.totalPages).toDouble();
    final yInterval = math.max(1.0, (maxY / 4).ceilToDouble());
    final interval = _xInterval(buckets.length);

    return SizedBox(
      height: 190,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: math.max(1, buckets.length - 1).toDouble(),
          minY: 0,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: yInterval,
            getDrawingHorizontalLine: (_) => FlLine(
              color: scheme.outlineVariant.withValues(alpha: 0.35),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => scheme.inverseSurface,
              getTooltipItems: (touchedSpots) => [
                for (final s in touchedSpots)
                  LineTooltipItem(
                    '${buckets[s.x.toInt()].tooltipLabel}\np. ${s.y.toInt()} / ${stat.book.totalPages}',
                    theme.textTheme.labelSmall!.copyWith(
                      color: scheme.onInverseSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 38,
                interval: yInterval,
                getTitlesWidget: (value, _) {
                  if (value == 0) return const SizedBox.shrink();
                  return Text(
                    '${value.toInt()}',
                    style: AppTypography.tabular(
                      theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: interval,
                getTitlesWidget: (value, _) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= buckets.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      buckets[idx].label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontSize: 10,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              preventCurveOverShooting: true,
              barWidth: 3,
              color: tone.accent,
              dotData: FlDotData(
                show: true,
                getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                  radius: 4,
                  color: tone.accent,
                  strokeWidth: 2,
                  strokeColor: scheme.surface,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                color: tone.accent.withValues(alpha: 0.14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
