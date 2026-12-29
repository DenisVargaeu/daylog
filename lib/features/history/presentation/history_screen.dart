import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/motion/daylog_motion.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/section_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../shared/models/caffeine_and_tags.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/user_preferences.dart';
import '../../../shared/widgets/daylog_motion_widgets.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/expressive_loading_screen.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../../shared/widgets/expressive_transitions.dart';
import '../../journal/data/journal_repository.dart';
import '../../settings/data/preferences_repository.dart';
import 'widgets/calendar_grid.dart';
import 'widgets/record_detail_panel.dart';

enum _HistoryViewMode { calendar, list }

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  _HistoryViewMode _viewMode = _HistoryViewMode.calendar;
  late DateTime _focusedMonth;
  late DateTime _selectedDate;
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedTagFilter;
  final Set<String> _removingDateKeys = <String>{};

  @override
  void initState() {
    super.initState();
    final today = DaylogDateUtils.today();
    _selectedDate = today;
    _focusedMonth = DateTime(today.year, today.month, 1);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _shiftMonth(int delta) {
    final next = DateTime(_focusedMonth.year, _focusedMonth.month + delta, 1);
    final today = DaylogDateUtils.today();
    final currentMonthStart = DateTime(today.year, today.month, 1);
    if (next.isAfter(currentMonthStart)) return;
    setState(() {
      _focusedMonth = next;
    });
  }

  void _jumpToToday() {
    final today = DaylogDateUtils.today();
    setState(() {
      _selectedDate = today;
      _focusedMonth = DateTime(today.year, today.month, 1);
    });
  }

  Future<void> _confirmAndDelete(DailyRecord record) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.t('journal_delete_confirm_title')),
        content: Text(
          l10n.tf('journal_delete_confirm_body', {
            'date': DaylogDateUtils.formatFriendlyDate(
              record.date,
              todayLabel: l10n.t('common_today'),
              yesterdayLabel: l10n.t('common_yesterday'),
              locale: l10n.languageCode,
            ),
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.t('common_cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.t('common_delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final removeDuration = DaylogMotion.resolveDuration(
      context,
      DaylogMotion.standard,
    );
    if (removeDuration > Duration.zero && mounted) {
      setState(() => _removingDateKeys.add(record.dateKey));
      await Future<void>.delayed(removeDuration);
    }
    await ref
        .read(journalRepositoryProvider)
        .deleteRecordByDateKey(record.dateKey);
    if (mounted) {
      setState(() => _removingDateKeys.remove(record.dateKey));
      showDaylogFeedback(
        context,
        message: l10n.t('journal_deleted'),
        icon: Icons.delete_outline_rounded,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final recordsAsync = ref.watch(allRecordsProvider);
    final habitsAsync = ref.watch(allHabitsProvider);
    final prefs = ref.watch(userPreferencesProvider);
    final l10n = context.l10n;

    final habitsById = {
      for (final h in habitsAsync.valueOrNull ?? const <HabitDefinition>[])
        h.id: h,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('history_title')),
      ),
      body: recordsAsync.when(
        loading: () => ExpressiveLoadingView(label: l10n.t('history_loading')),
        error: (e, _) => Center(
          child: Padding(
            padding: AppSpacing.pagePadding,
            child: EmptyStateView(
              icon: Icons.error_outline_rounded,
              title: l10n.t('history_error_title'),
              message: e.toString(),
              actionLabel: l10n.t('common_retry'),
              onAction: () => ref.invalidate(allRecordsProvider),
            ),
          ),
        ),
        data: (records) {
          final recordsByKey = {for (final r in records) r.dateKey: r};

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<_HistoryViewMode>(
                    segments: [
                      ButtonSegment(
                        value: _HistoryViewMode.calendar,
                        icon: const Icon(Icons.calendar_month_rounded),
                        label: Text(l10n.t('history_calendar')),
                      ),
                      ButtonSegment(
                        value: _HistoryViewMode.list,
                        icon: const Icon(Icons.view_agenda_outlined),
                        label: Text(l10n.t('history_all_entries')),
                      ),
                    ],
                    selected: {_viewMode},
                    onSelectionChanged: (s) =>
                        setState(() => _viewMode = s.first),
                  ),
                ),
              ),
              Expanded(
                child: ExpressiveSlideSwitcher(
                  transitionDirection:
                      _viewMode == _HistoryViewMode.list ? 1 : -1,
                  child: _viewMode == _HistoryViewMode.calendar
                      ? _buildCalendarBody(
                          recordsByKey: recordsByKey,
                          habitsById: habitsById,
                          prefs: prefs,
                        )
                      : _buildListBody(
                          records: records,
                          prefs: prefs,
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCalendarBody({
    required Map<String, DailyRecord> recordsByKey,
    required Map<int, HabitDefinition> habitsById,
    required UserPreferences prefs,
  }) {
    final selectedKey = DaylogDateUtils.toDateKey(_selectedDate);
    final selectedRecord = recordsByKey[selectedKey];

    return ListView(
      key: const ValueKey('calendar_view'),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        ExpressiveCalendarGrid(
          focusedMonth: _focusedMonth,
          selectedDate: _selectedDate,
          recordsByDateKey: recordsByKey,
          onSelectDate: (date) => setState(() => _selectedDate = date),
          onPreviousMonth: () => _shiftMonth(-1),
          onNextMonth: () => _shiftMonth(1),
          onJumpToday: _jumpToToday,
        ),
        const FlatSectionDivider(height: 24),
        AnimatedSize(
          duration: DaylogMotion.resolveDuration(
            context,
            DaylogMotion.medium,
          ),
          curve: DaylogMotion.emphasizedDecelerate,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: DaylogMotion.resolveDuration(
              context,
              DaylogMotion.standard,
            ),
            switchInCurve: DaylogMotion.emphasizedDecelerate,
            switchOutCurve: DaylogMotion.emphasizedAccelerate,
            transitionBuilder: (child, animation) {
              final slide = Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(animation);
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: slide, child: child),
              );
            },
            child: KeyedSubtree(
              key: ValueKey(selectedKey),
              child: RecordDetailPanel(
                date: _selectedDate,
                record: selectedRecord,
                habitsById: habitsById,
                prefs: prefs,
                onEdit: () => context.push('/entry/$selectedKey'),
                onDelete: () {
                  if (selectedRecord != null) {
                    _confirmAndDelete(selectedRecord);
                  }
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildListBody({
    required List<DailyRecord> records,
    required UserPreferences prefs,
  }) {
    final l10n = context.l10n;
    final query = _searchQuery.trim().toLowerCase();
    // Collect distinct tags present in user's records for 1-tap filtering.
    final tagCounts = <String, int>{};
    for (final r in records) {
      for (final tag in r.dayTags) {
        tagCounts[tag] = (tagCounts[tag] ?? 0) + 1;
      }
    }
    final availableTags = tagCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final activeTag = (_selectedTagFilter != null &&
            tagCounts.containsKey(_selectedTagFilter))
        ? _selectedTagFilter
        : null;

    final filtered = records.where((r) {
      if (activeTag != null && !r.dayTags.contains(activeTag)) {
        return false;
      }
      if (query.isEmpty) return true;
      if (r.notes != null && r.notes!.toLowerCase().contains(query)) {
        return true;
      }
      if (r.mood != null &&
          (r.mood!.label.toLowerCase().contains(query) ||
              l10n.moodLabel(r.mood!).toLowerCase().contains(query))) {
        return true;
      }
      if (r.dayTags.any(
        (tag) =>
            tag.toLowerCase().contains(query) ||
            l10n.dayTagLabel(tag).toLowerCase().contains(query),
      )) {
        return true;
      }
      if (r.caffeineLogs.any(
        (c) =>
            c.drinkType.defaultLabel.toLowerCase().contains(query) ||
            l10n
                .caffeineDrinkLabel(c.drinkType)
                .toLowerCase()
                .contains(query) ||
            (c.note?.toLowerCase().contains(query) ?? false),
      )) {
        return true;
      }
      if (r.activities.any(
        (a) =>
            a.type.label.toLowerCase().contains(query) ||
            l10n.activityTypeLabel(a.type).toLowerCase().contains(query) ||
            (a.note?.toLowerCase().contains(query) ?? false),
      )) {
        return true;
      }
      if (r.foodLogs.any(
        (f) =>
            f.foodName.toLowerCase().contains(query) ||
            (f.note?.toLowerCase().contains(query) ?? false),
      )) {
        return true;
      }
      if (r.readingLogs.any(
        (rl) => rl.bookTitle.toLowerCase().contains(query),
      )) {
        return true;
      }
      if (DaylogDateUtils.formatFriendlyDate(
        r.date,
        todayLabel: l10n.t('common_today'),
        yesterdayLabel: l10n.t('common_yesterday'),
        locale: l10n.languageCode,
      ).toLowerCase().contains(query)) {
        return true;
      }
      return false;
    }).toList();

    // Group filtered records by month label.
    final grouped = <String, List<DailyRecord>>{};
    for (final r in filtered) {
      final monthLabel =
          DaylogDateUtils.formatMonthYear(r.date, locale: l10n.languageCode);
      grouped.putIfAbsent(monthLabel, () => []).add(r);
    }

    return ListView(
      key: const ValueKey('list_view'),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: l10n.t('history_search_hint'),
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                    icon: const Icon(Icons.close_rounded),
                  )
                : null,
          ),
          onChanged: (v) => setState(() => _searchQuery = v),
        ),
        if (availableTags.isNotEmpty) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    selected: activeTag == null,
                    showCheckmark: false,
                    label: Text(l10n.t('common_all')),
                    onSelected: (_) =>
                        setState(() => _selectedTagFilter = null),
                  ),
                ),
                for (final entry in availableTags)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      selected: activeTag == entry.key,
                      showCheckmark: false,
                      avatar: Icon(
                        BuiltInDayTag.iconForKey(entry.key),
                        size: 15,
                      ),
                      label: Text(
                        '${l10n.dayTagLabel(entry.key)} (${entry.value})',
                      ),
                      onSelected: (selected) => setState(
                        () => _selectedTagFilter = selected ? entry.key : null,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (records.isEmpty)
          EmptyStateView(
            icon: Icons.history_rounded,
            title: l10n.t('history_no_entries_title'),
            message: l10n.t('history_no_entries_body'),
            actionLabel: l10n.t('home_start_today_log'),
            onAction: () => context.go('/journal'),
          )
        else if (filtered.isEmpty)
          EmptyStateView(
            icon: Icons.search_off_rounded,
            title: l10n.t('history_no_matches_title'),
            message: l10n.t('history_no_matches_body'),
            compact: true,
          )
        else
          for (final entry in grouped.entries) ...[
            SectionHeader(
              title: entry.key,
              subtitle: l10n.entriesCount(entry.value.length),
            ),
            ExpressiveGroup(
              children: [
                for (final r in entry.value)
                  AnimatedSize(
                    key: ValueKey('history_row_${r.dateKey}'),
                    duration: DaylogMotion.resolveDuration(
                      context,
                      DaylogMotion.standard,
                    ),
                    curve: DaylogMotion.emphasizedDecelerate,
                    alignment: Alignment.topCenter,
                    child: _removingDateKeys.contains(r.dateKey)
                        ? const SizedBox.shrink()
                        : _HistoryListRow(
                            record: r,
                            prefs: prefs,
                            onTap: () => context.push('/entry/${r.dateKey}'),
                            onDelete: () => _confirmAndDelete(r),
                          ),
                  ),
              ],
            ),
          ],
      ],
    );
  }
}

class _HistoryListRow extends StatelessWidget {
  const _HistoryListRow({
    required this.record,
    required this.prefs,
    required this.onTap,
    required this.onDelete,
  });

  final DailyRecord record;
  final UserPreferences prefs;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;

    final chips = <(IconData, String, Color)>[
      if (record.sleepMinutes != null)
        (
          Icons.bedtime_rounded,
          UnitConverter.formatSleepDuration(record.sleepMinutes!),
          SectionColors.sleep(brightness).accent,
        ),
      if (record.totalActivityMinutes > 0)
        (
          Icons.directions_walk_rounded,
          UnitConverter.formatActivityDuration(record.totalActivityMinutes),
          SectionColors.activity(brightness).accent,
        ),
      if (record.foodLogs.isNotEmpty)
        (
          Icons.restaurant_rounded,
          '~${record.totalFoodCalories} kcal',
          SectionColors.food(brightness).accent,
        ),
      if (record.hydrationMl != null && record.hydrationMl! > 0)
        (
          Icons.water_drop_rounded,
          UnitConverter.formatHydration(
            record.hydrationMl!,
            prefs.hydrationUnit,
          ),
          SectionColors.hydration(brightness).accent,
        ),
      if (record.weightKg != null)
        (
          Icons.monitor_weight_outlined,
          UnitConverter.formatWeight(record.weightKg!, prefs.weightUnit),
          SectionColors.body(brightness).accent,
        ),
      if (record.readingLogs.isNotEmpty)
        (
          Icons.menu_book_rounded,
          record.readingLogs.length == 1
              ? 'p. ${record.readingLogs.first.pageNumber}/${record.readingLogs.first.totalPages}'
              : context.l10n.booksCount(record.readingLogs.length),
          SectionColors.reading(brightness).accent,
        ),
      if (record.caffeineLogs.isNotEmpty)
        (
          Icons.coffee_rounded,
          '~${record.totalCaffeineMg} mg',
          SectionColors.food(brightness).accent,
        ),
      if (record.dayTags.isNotEmpty)
        (
          BuiltInDayTag.iconForKey(record.dayTags.first),
          record.dayTags.length == 1
              ? context.l10n.dayTagLabel(record.dayTags.first)
              : '${context.l10n.dayTagLabel(record.dayTags.first)} +${record.dayTags.length - 1}',
          SectionColors.mood(brightness).accent,
        ),
    ];

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: record.mood != null
                    ? record.mood!.accentColor(scheme).withValues(alpha: 0.14)
                    : scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                record.mood?.icon ?? Icons.book_outlined,
                color: record.mood != null
                    ? record.mood!.accentColor(scheme)
                    : scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          DaylogDateUtils.formatFriendlyDate(
                            record.date,
                            todayLabel: context.l10n.t('common_today'),
                            yesterdayLabel: context.l10n.t('common_yesterday'),
                            locale: context.l10n.languageCode,
                          ),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      if (record.mood != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: record.mood!
                                .accentColor(scheme)
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            context.l10n.moodLabel(record.mood!),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: record.mood!.accentColor(scheme),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (chips.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        for (final chip in chips.take(4))
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                chip.$1,
                                size: 13,
                                color: chip.$3,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                chip.$2,
                                style: AppTypography.tabular(
                                  theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                  if (record.notes != null &&
                      record.notes!.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      record.notes!.trim(),
                      style: theme.textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              onPressed: onDelete,
              tooltip: context.l10n.t('journal_delete_entry'),
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
