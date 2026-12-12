import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_shapes.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/models/daily_record.dart';
import '../../../../shared/widgets/expressive_section.dart';

/// Material 3 Expressive monthly calendar grid highlighting recorded days.
class ExpressiveCalendarGrid extends StatelessWidget {
  const ExpressiveCalendarGrid({
    super.key,
    required this.focusedMonth,
    required this.selectedDate,
    required this.recordsByDateKey,
    required this.onSelectDate,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onJumpToday,
  });

  final DateTime focusedMonth;
  final DateTime selectedDate;
  final Map<String, DailyRecord> recordsByDateKey;
  final ValueChanged<DateTime> onSelectDate;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onJumpToday;

  static const Map<String, List<String>> _weekdaysByLocale = {
    'en': ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
    'sk': ['P', 'U', 'S', 'Š', 'P', 'S', 'N'],
    'de': ['M', 'D', 'M', 'D', 'F', 'S', 'S'],
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final weekdays =
        _weekdaysByLocale[l10n.languageCode] ?? _weekdaysByLocale['en']!;
    final today = DaylogDateUtils.today();
    final isCurrentMonth =
        focusedMonth.year == today.year && focusedMonth.month == today.month;

    final cells = DaylogDateUtils.buildMonthGrid(focusedMonth);
    final monthRecordCount = cells
        .whereType<DateTime>()
        .where(
          (d) => recordsByDateKey.containsKey(DaylogDateUtils.toDateKey(d)),
        )
        .length;

    return ExpressiveSurface(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      child: Column(
        children: [
          Row(
            children: [
              IconButton.filledTonal(
                onPressed: onPreviousMonth,
                tooltip: l10n.t('history_prev_month'),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      DaylogDateUtils.formatMonthYear(
                        focusedMonth,
                        locale: l10n.languageCode,
                      ),
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      monthRecordCount == 0
                          ? l10n.t('history_no_entries_title')
                          : l10n.daysCount(monthRecordCount),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (!isCurrentMonth)
                TextButton(
                  onPressed: onJumpToday,
                  child: Text(l10n.t('history_jump_today')),
                ),
              IconButton.filledTonal(
                onPressed: isCurrentMonth ? null : onNextMonth,
                tooltip: l10n.t('history_next_month'),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final label in weekdays)
                Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cells.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              childAspectRatio: 1.0,
            ),
            itemBuilder: (context, index) {
              final date = cells[index];
              if (date == null) return const SizedBox.shrink();

              final dateKey = DaylogDateUtils.toDateKey(date);
              final record = recordsByDateKey[dateKey];
              final hasRecord = record != null;
              final isSelected = DaylogDateUtils.isSameDay(date, selectedDate);
              final isToday = DaylogDateUtils.isSameDay(date, today);
              final isFuture = date.isAfter(today);

              Color? bgColor;
              Color textColor;
              if (isSelected) {
                bgColor = scheme.primary;
                textColor = scheme.onPrimary;
              } else if (hasRecord) {
                bgColor = scheme.secondaryContainer.withValues(alpha: 0.85);
                textColor = scheme.onSecondaryContainer;
              } else {
                bgColor = Colors.transparent;
                textColor = isFuture
                    ? scheme.onSurfaceVariant.withValues(alpha: 0.38)
                    : scheme.onSurface;
              }

              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(
                    isSelected ? 18 : AppShapes.chipRadius,
                  ),
                  border: isToday && !isSelected
                      ? Border.all(color: scheme.primary, width: 1.5)
                      : null,
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(
                    isSelected ? 18 : AppShapes.chipRadius,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: isFuture
                        ? null
                        : () {
                            HapticFeedback.selectionClick();
                            onSelectDate(date);
                          },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${date.day}',
                          style: AppTypography.tabular(
                            theme.textTheme.bodyMedium?.copyWith(
                              color: textColor,
                              fontWeight: (isSelected || isToday || hasRecord)
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        SizedBox(
                          height: 5,
                          child: hasRecord
                              ? Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isSelected
                                        ? scheme.onPrimary
                                        : (record.mood?.accentColor(scheme) ??
                                            scheme.primary),
                                  ),
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
