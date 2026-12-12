import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/section_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/user_preferences.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/expressive_loading_screen.dart';
import '../../../shared/widgets/expressive_section.dart';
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete entry?'),
        content: Text(
          'Remove the entry for ${DaylogDateUtils.formatFriendlyDate(record.date)}? This cannot be undone unless you have a backup.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref
        .read(journalRepositoryProvider)
        .deleteRecordByDateKey(record.dateKey);
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Entry deleted')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final recordsAsync = ref.watch(allRecordsProvider);
    final habitsAsync = ref.watch(allHabitsProvider);
    final prefs = ref.watch(userPreferencesProvider);

    final habitsById = {
      for (final h in habitsAsync.valueOrNull ?? const <HabitDefinition>[])
        h.id: h,
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
      ),
      body: recordsAsync.when(
        loading: () => const ExpressiveLoadingView(label: 'Loading history...'),
        error: (e, _) => Center(
          child: Padding(
            padding: AppSpacing.pagePadding,
            child: EmptyStateView(
              icon: Icons.error_outline_rounded,
              title: 'Unable to load history',
              message: e.toString(),
              actionLabel: 'Retry',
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
                    segments: const [
                      ButtonSegment(
                        value: _HistoryViewMode.calendar,
                        icon: Icon(Icons.calendar_month_rounded),
                        label: Text('Calendar'),
                      ),
                      ButtonSegment(
                        value: _HistoryViewMode.list,
                        icon: Icon(Icons.view_agenda_outlined),
                        label: Text('All entries'),
                      ),
                    ],
                    selected: {_viewMode},
                    onSelectionChanged: (s) =>
                        setState(() => _viewMode = s.first),
                  ),
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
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
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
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
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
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
      ],
    );
  }

  Widget _buildListBody({
    required List<DailyRecord> records,
    required UserPreferences prefs,
  }) {
    final query = _searchQuery.trim().toLowerCase();
    final filtered = query.isEmpty
        ? records
        : records.where((r) {
            if (r.notes != null && r.notes!.toLowerCase().contains(query)) {
              return true;
            }
            if (r.mood != null && r.mood!.label.toLowerCase().contains(query)) {
              return true;
            }
            if (r.activities.any(
              (a) =>
                  a.type.label.toLowerCase().contains(query) ||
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
            if (DaylogDateUtils.formatFriendlyDate(r.date)
                .toLowerCase()
                .contains(query)) {
              return true;
            }
            return false;
          }).toList();

    // Group filtered records by month label.
    final grouped = <String, List<DailyRecord>>{};
    for (final r in filtered) {
      final monthLabel = DaylogDateUtils.formatMonthYear(r.date);
      grouped.putIfAbsent(monthLabel, () => []).add(r);
    }

    return ListView(
      key: const ValueKey('list_view'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Search notes, moods, foods, or activities',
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
        const SizedBox(height: 12),
        if (records.isEmpty)
          EmptyStateView(
            icon: Icons.history_rounded,
            title: 'No entries yet',
            message:
                'As you record days in Daylog, they will appear here chronologically.',
            actionLabel: 'Log today',
            onAction: () => context.go('/journal'),
          )
        else if (filtered.isEmpty)
          const EmptyStateView(
            icon: Icons.search_off_rounded,
            title: 'No matching entries',
            message: 'Try a different keyword or clear the search filter.',
            compact: true,
          )
        else
          for (final entry in grouped.entries) ...[
            SectionHeader(
              title: entry.key,
              subtitle:
                  '${entry.value.length} ${entry.value.length == 1 ? 'entry' : 'entries'}',
            ),
            ExpressiveGroup(
              children: [
                for (final r in entry.value)
                  _HistoryListRow(
                    record: r,
                    prefs: prefs,
                    onTap: () => context.push('/entry/${r.dateKey}'),
                    onDelete: () => _confirmAndDelete(r),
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
    ];

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                          DaylogDateUtils.formatFriendlyDate(record.date),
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
                            record.mood!.label,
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
              tooltip: 'Delete entry',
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
