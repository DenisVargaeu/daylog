import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/motion/daylog_motion.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/section_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/models/book_item.dart';
import '../../../shared/models/caffeine_and_tags.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/food_item.dart';
import '../../../shared/models/medication_item.dart';
import '../../../shared/models/mood_level.dart';
import '../../../shared/models/sleep_quality.dart';
import '../../../shared/widgets/daylog_motion_widgets.dart';
import '../../../shared/widgets/estimate_disclaimer_banner.dart';
import '../../../shared/widgets/expressive_loading_screen.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../../shared/widgets/expressive_transitions.dart';
import '../../../shared/widgets/metric_pill.dart';
import '../data/journal_repository.dart';
import '../../analytics/domain/weight_goal_calculator.dart';
import '../../analytics/presentation/widgets/weight_goal_widgets.dart';
import '../../breathing/presentation/manual_breathing_sheet.dart';
import '../../medications/presentation/medication_editor_sheet.dart';
import '../../modules/data/module_repository.dart';
import '../../screen_time/data/screen_time_service.dart';
import '../../settings/data/preferences_repository.dart';
import '../../smart_log/presentation/smart_log_sheet.dart';
import '../../steps/data/step_counter_service.dart';
import 'widgets/activity_editor_sheet.dart';
import 'widgets/body_measurements_section.dart';
import 'widgets/caffeine_and_tags_section.dart';
import 'widgets/food_picker_sheet.dart';
import 'widgets/hydration_picker_section.dart';
import 'widgets/reading_journal_section.dart';
import 'widgets/sleep_picker_section.dart';

enum _JournalFocusTab {
  all('journal_tab_all', Icons.apps_rounded),
  checkin('journal_tab_checkin', Icons.mood_outlined),
  food('journal_tab_food', Icons.restaurant_outlined),
  activity('journal_tab_activity', Icons.directions_walk_rounded),
  reading('journal_tab_reading', Icons.menu_book_rounded),
  medications('journal_tab_meds', Icons.medication_outlined),
  more('journal_tab_habits', Icons.task_alt_rounded);

  const _JournalFocusTab(this.labelKey, this.icon);
  final String labelKey;
  final IconData icon;
}

/// Daily journal editor screen.
///
/// Used both as the primary `Journal` navigation destination (defaulting to
/// today) and as a pushed `/entry/:dateKey` editor for past entries.
class JournalScreen extends ConsumerStatefulWidget {
  const JournalScreen({
    super.key,
    this.initialDateKey,
    this.isStandalonePage = false,
  });

  final String? initialDateKey;
  final bool isStandalonePage;

  @override
  ConsumerState<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends ConsumerState<JournalScreen> {
  final _formKey = GlobalKey<FormState>();

  late DateTime _selectedDate;
  DailyRecord? _existingRecord;
  DateTime? _loadedUpdatedAt;
  bool _hasUnsavedChanges = false;
  bool _loading = true;
  bool _saving = false;
  bool _showMeasurements = false;
  _JournalFocusTab _focusTab = _JournalFocusTab.all;
  int _focusSlideDir = 1;

  MoodLevel? _mood;
  int? _sleepMinutes;
  SleepQuality? _sleepQuality;
  int? _hydrationMl;
  int? _steps;
  int? _screenTimeMinutes;
  int? _pulseBpm;
  bool _stepsManuallyEdited = false;
  bool _screenTimeManuallyEdited = false;
  bool _pulseManuallyEdited = false;
  double? _weightKg;
  double? _heightCm;
  List<ActivityItem> _activities = [];
  List<FoodLogItem> _foodLogs = [];
  Set<int> _completedHabitIds = {};
  List<BookReadingLogItem> _readingLogs = [];
  List<MedicationLogItem> _medicationLogs = [];
  List<CaffeineLogItem> _caffeineLogs = [];
  List<String> _dayTags = [];

  final _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDateKey != null
        ? (DaylogDateUtils.tryParseDateKey(widget.initialDateKey!) ??
            DaylogDateUtils.today())
        : DaylogDateUtils.today();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDate(_selectedDate);
    });
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadDate(DateTime date) async {
    final normalized = DaylogDateUtils.dateOnly(date);
    setState(() {
      _selectedDate = normalized;
      _loading = true;
    });

    try {
      final dateKey = DaylogDateUtils.toDateKey(normalized);
      final record =
          await ref.read(journalRepositoryProvider).getRecordByDateKey(dateKey);
      if (!mounted) return;
      _applyRecordToForm(record);
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.tf('journal_load_error', {'error': error}),
          ),
        ),
      );
    }
  }

  void _applyRecordToForm(DailyRecord? record) {
    _existingRecord = record;
    _loadedUpdatedAt = record?.updatedAt;
    _hasUnsavedChanges = false;
    _mood = record?.mood;
    _sleepMinutes = record?.sleepMinutes;
    _sleepQuality = record?.sleepQuality;
    _hydrationMl = (record?.hydrationMl != null && record!.hydrationMl! > 0)
        ? record.hydrationMl
        : null;
    _steps =
        (record?.steps != null && record!.steps! > 0) ? record.steps : null;
    _screenTimeMinutes =
        (record?.screenTimeMinutes != null && record!.screenTimeMinutes! > 0)
            ? record.screenTimeMinutes
            : null;
    _pulseBpm = record?.pulseBpm;
    _stepsManuallyEdited = false;
    _screenTimeManuallyEdited = false;
    _pulseManuallyEdited = false;
    _weightKg = record?.weightKg;
    _heightCm = record?.heightCm;
    _activities = List<ActivityItem>.from(record?.activities ?? const []);
    _foodLogs = List<FoodLogItem>.from(record?.foodLogs ?? const []);
    _completedHabitIds = Set<int>.from(record?.completedHabitIds ?? const {});
    _readingLogs = List<BookReadingLogItem>.from(
      record?.readingLogs ?? const [],
    );
    _medicationLogs = List<MedicationLogItem>.from(
      record?.medicationLogs ?? const [],
    );
    _caffeineLogs = List<CaffeineLogItem>.from(
      record?.caffeineLogs ?? const [],
    );
    _dayTags = List<String>.from(record?.dayTags ?? const []);

    _notesController.text = record?.notes ?? '';
    _showMeasurements = record?.weightKg != null || record?.heightCm != null;

    setState(() {
      _loading = false;
    });
  }

  Future<bool> _confirmDiscardUnsavedChanges() async {
    if (!_hasUnsavedChanges) return true;
    final l10n = context.l10n;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.t('journal_unsaved_title')),
        content: Text(l10n.t('journal_unsaved_body')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.t('journal_keep_editing')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.t('journal_discard')),
          ),
        ],
      ),
    );
    return discard == true;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000, 1, 1),
      lastDate: DaylogDateUtils.today(),
    );
    if (picked != null && !DaylogDateUtils.isSameDay(picked, _selectedDate)) {
      if (!await _confirmDiscardUnsavedChanges()) return;
      if (!mounted) return;
      await _loadDate(picked);
    }
  }

  Future<void> _stepDate(int days) async {
    final target = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day + days,
    );
    if (DaylogDateUtils.isFutureDay(target)) return;
    if (!await _confirmDiscardUnsavedChanges()) return;
    if (!mounted) return;
    await _loadDate(target);
  }

  Future<void> _persistFoodLogsImmediately() async {
    final dateKey = DaylogDateUtils.toDateKey(_selectedDate);
    try {
      final repo = ref.read(journalRepositoryProvider);
      await repo.replaceFoodLogs(dateKey, List<FoodLogItem>.from(_foodLogs));
      final saved = await repo.getRecordByDateKey(dateKey);
      if (!mounted) return;
      if (saved != null) {
        _existingRecord = saved;
        _loadedUpdatedAt = saved.updatedAt;
      }
    } catch (error) {
      if (!mounted) return;
      showDaylogFeedback(
        context,
        message: context.l10n.tf('journal_save_error', {'error': error}),
        isError: true,
      );
    }
  }

  Future<void> _logManualBreathing() async {
    final entry = await ManualBreathingSheet.show(
      context,
      initialPulseBpm: _pulseBpm,
    );
    if (entry == null || !mounted) return;

    final l10n = context.l10n;
    final dateKey = DaylogDateUtils.toDateKey(_selectedDate);
    final item = entry.toActivityItem(l10n);

    setState(() {
      _activities.add(item);
      if (!_dayTags.any((t) => t.toLowerCase() == 'breathing')) {
        _dayTags.add('breathing');
      }
      if (entry.pulseBpm != null) {
        _pulseBpm = entry.pulseBpm;
        _pulseManuallyEdited = true;
      }
    });

    await _persistActivitiesImmediately();
    await _persistDayTagsImmediately();
    if (entry.pulseBpm != null) {
      await ref
          .read(journalRepositoryProvider)
          .setPulseBpmForDate(dateKey, entry.pulseBpm);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.t('breath_saved_msg'))),
    );
  }

  Future<void> _persistActivitiesImmediately() async {
    final dateKey = DaylogDateUtils.toDateKey(_selectedDate);
    try {
      final repo = ref.read(journalRepositoryProvider);
      await repo.replaceActivities(
        dateKey,
        List<ActivityItem>.from(_activities),
      );
      final saved = await repo.getRecordByDateKey(dateKey);
      if (!mounted) return;
      if (saved != null) {
        _existingRecord = saved;
        _loadedUpdatedAt = saved.updatedAt;
      }
    } catch (error) {
      if (!mounted) return;
      showDaylogFeedback(
        context,
        message: context.l10n.tf('journal_save_error', {'error': error}),
        isError: true,
      );
    }
  }

  Future<void> _persistCaffeineImmediately() async {
    final dateKey = DaylogDateUtils.toDateKey(_selectedDate);
    try {
      final repo = ref.read(journalRepositoryProvider);
      await repo.replaceCaffeineLogs(
        dateKey,
        List<CaffeineLogItem>.from(_caffeineLogs),
      );
      final saved = await repo.getRecordByDateKey(dateKey);
      if (!mounted) return;
      if (saved != null) {
        _existingRecord = saved;
        _loadedUpdatedAt = saved.updatedAt;
      }
    } catch (error) {
      if (!mounted) return;
      showDaylogFeedback(
        context,
        message: context.l10n.tf('journal_save_error', {'error': error}),
        isError: true,
      );
    }
  }

  Future<void> _persistDayTagsImmediately() async {
    final dateKey = DaylogDateUtils.toDateKey(_selectedDate);
    try {
      final repo = ref.read(journalRepositoryProvider);
      await repo.setDayTags(dateKey, List<String>.from(_dayTags));
      final saved = await repo.getRecordByDateKey(dateKey);
      if (!mounted) return;
      if (saved != null) {
        _existingRecord = saved;
        _loadedUpdatedAt = saved.updatedAt;
      }
    } catch (error) {
      if (!mounted) return;
      showDaylogFeedback(
        context,
        message: context.l10n.tf('journal_save_error', {'error': error}),
        isError: true,
      );
    }
  }

  Future<void> _addOrEditActivity({ActivityItem? existing, int? index}) async {
    final result = await ActivityEditorSheet.show(context, initial: existing);
    if (result == null) return;
    setState(() {
      if (index != null) {
        _activities[index] = result;
      } else {
        _activities.add(result);
      }
    });
    await _persistActivitiesImmediately();
  }

  Future<void> _addOrEditFoodLog({FoodLogItem? existing, int? index}) async {
    final result = await FoodPickerSheet.show(context, initial: existing);
    if (result == null) return;
    setState(() {
      if (index != null) {
        _foodLogs[index] = result;
      } else {
        _foodLogs.add(result);
      }
    });
    await _persistFoodLogsImmediately();
  }

  Future<void> _promptNewHabit() async {
    final createdId = await showDialog<int>(
      context: context,
      builder: (_) => const _NewHabitDialog(),
    );

    if (createdId != null && mounted) {
      setState(() {
        _hasUnsavedChanges = true;
        _completedHabitIds.add(createdId);
      });
    }
  }

  Future<void> _addBook() async {
    final result = await showBookEditorSheet(context);
    if (result == null || !mounted) return;
    await ref.read(journalRepositoryProvider).createBook(
          title: result.title,
          totalPages: result.totalPages,
        );
  }

  Future<void> _editBook(BookItem book) async {
    final result = await showBookEditorSheet(context, existing: book);
    if (result == null || !mounted) return;
    await ref.read(journalRepositoryProvider).updateBook(
          id: book.id,
          title: result.title,
          totalPages: result.totalPages,
        );
    setState(() {
      _readingLogs = [
        for (final log in _readingLogs)
          if (log.bookId == book.id)
            log.copyWith(
              bookTitle: result.title,
              totalPages: result.totalPages,
              pageNumber: log.pageNumber.clamp(0, result.totalPages),
            )
          else
            log,
      ];
    });
  }

  Future<void> _archiveBook(BookItem book) async {
    await ref
        .read(journalRepositoryProvider)
        .setBookArchived(book.id, archived: !book.isArchived);
  }

  Future<void> _deleteBook(BookItem book) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.t('reading_delete_confirm_title')),
        content: Text(
          l10n.tf('reading_delete_confirm_body', {'title': book.title}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.t('common_cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.t('common_delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(journalRepositoryProvider).deleteBook(book.id);
    setState(() {
      _readingLogs.removeWhere((l) => l.bookId == book.id);
    });
  }

  void _logBookPage(BookItem book, int pageNumber) {
    final clamped = pageNumber.clamp(0, book.totalPages);
    setState(() {
      _hasUnsavedChanges = true;
      final idx = _readingLogs.indexWhere((l) => l.bookId == book.id);
      final updated = BookReadingLogItem(
        id: idx >= 0 ? _readingLogs[idx].id : null,
        bookId: book.id,
        bookTitle: book.title,
        totalPages: book.totalPages,
        pageNumber: clamped,
      );
      if (idx >= 0) {
        _readingLogs[idx] = updated;
      } else {
        _readingLogs.add(updated);
      }
    });
  }

  void _clearBookTodayLog(int bookId) {
    setState(() {
      _hasUnsavedChanges = true;
      _readingLogs.removeWhere((l) => l.bookId == bookId);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      showDaylogFeedback(
        context,
        message: context.l10n.t('journal_fix_fields'),
        isError: true,
      );
      return;
    }

    final now = DateTime.now();
    final dateKey = DaylogDateUtils.toDateKey(_selectedDate);
    final record = DailyRecord(
      id: _existingRecord?.id,
      dateKey: dateKey,
      weightKg: _weightKg,
      heightCm: _heightCm,
      sleepMinutes: _sleepMinutes,
      sleepQuality: _sleepQuality,
      hydrationMl:
          (_hydrationMl != null && _hydrationMl! > 0) ? _hydrationMl : null,
      steps: _stepsManuallyEdited
          ? ((_steps != null && _steps! > 0) ? _steps : null)
          : ((_steps != null && _steps! > 0) ? _steps : _existingRecord?.steps),
      screenTimeMinutes: _screenTimeManuallyEdited
          ? ((_screenTimeMinutes != null && _screenTimeMinutes! > 0)
              ? _screenTimeMinutes
              : null)
          : ((_screenTimeMinutes != null && _screenTimeMinutes! > 0)
              ? _screenTimeMinutes
              : _existingRecord?.screenTimeMinutes),
      pulseBpm: _pulseManuallyEdited ? _pulseBpm : _existingRecord?.pulseBpm,
      mood: _mood,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      activities: List.unmodifiable(_activities),
      foodLogs: List.unmodifiable(_foodLogs),
      completedHabitIds: Set.unmodifiable(_completedHabitIds),
      readingLogs: List.unmodifiable(_readingLogs),
      medicationLogs: List.unmodifiable(_medicationLogs),
      caffeineLogs: List.unmodifiable(_caffeineLogs),
      dayTags: DayTagCodec.normalizeList(_dayTags),
      createdAt: _existingRecord?.createdAt ?? now,
      updatedAt: now,
    );

    if (!record.hasAnyContent) {
      showDaylogFeedback(
        context,
        message: context.l10n.t('journal_need_one_detail'),
        isError: true,
        icon: Icons.info_outline_rounded,
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(journalRepositoryProvider).saveRecord(record);
      final saved =
          await ref.read(journalRepositoryProvider).getRecordByDateKey(dateKey);
      if (!mounted) return;
      setState(() {
        _existingRecord = saved;
        _loadedUpdatedAt = saved?.updatedAt;
        _hasUnsavedChanges = false;
        _saving = false;
      });
      showDaylogFeedback(
        context,
        message:
            '${context.l10n.t('journal_saved')} · ${DaylogDateUtils.formatShortDate(_selectedDate, locale: context.l10n.languageCode)}',
      );
      if (widget.isStandalonePage && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showDaylogFeedback(
        context,
        message: context.l10n.tf('journal_save_error', {'error': error}),
        isError: true,
      );
    }
  }

  Future<void> _deleteEntry() async {
    if (_existingRecord == null) return;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.t('journal_delete_confirm_title')),
        content: Text(
          l10n.tf('journal_delete_confirm_body', {
            'date': DaylogDateUtils.formatFriendlyDate(
              _selectedDate,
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
    if (confirmed != true) return;

    await ref
        .read(journalRepositoryProvider)
        .deleteRecordByDateKey(_existingRecord!.dateKey);
    if (!mounted) return;

    showDaylogFeedback(
      context,
      message: l10n.t('journal_deleted'),
      icon: Icons.delete_outline_rounded,
    );

    if (widget.isStandalonePage && Navigator.of(context).canPop()) {
      Navigator.of(context).pop(true);
    } else {
      await _loadDate(_selectedDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(userPreferencesProvider);
    final currentDateKey = DaylogDateUtils.toDateKey(_selectedDate);

    ref.listen<AsyncValue<List<DailyRecord>>>(allRecordsProvider, (_, next) {
      if (_loading || _saving || _hasUnsavedChanges) return;
      final records = next.valueOrNull;
      if (records == null) return;
      final currentKey = DaylogDateUtils.toDateKey(_selectedDate);
      DailyRecord? latest;
      for (final r in records) {
        if (r.dateKey == currentKey) {
          latest = r;
          break;
        }
      }
      final changed = (latest == null && _existingRecord != null) ||
          (latest != null &&
              (_existingRecord == null ||
                  latest.updatedAt != _loadedUpdatedAt));
      if (changed) {
        _applyRecordToForm(latest);
      }
    });

    final habitsAsync = ref.watch(activeHabitsProvider);
    final booksAsync = ref.watch(activeBooksProvider);
    final medsAsync = ref.watch(activeMedicationsProvider);
    final moduleBundle = ref.watch(activeModuleBundleProvider);
    final latestBookPages = ref.watch(latestBookPagesProvider);
    final previousBody = ref.watch(
      previousBodyMeasurementsProvider(currentDateKey),
    );
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final moodTone = SectionColors.mood(brightness);
    final sleepTone = SectionColors.sleep(brightness);
    final waterTone = SectionColors.hydration(brightness);
    final foodTone = SectionColors.food(brightness);
    final activityTone = SectionColors.activity(brightness);
    final readingTone = SectionColors.reading(brightness);
    final medsTone = SectionColors.medications(brightness);
    final habitsTone = SectionColors.habits(brightness);
    final notesTone = SectionColors.notes(brightness);
    final allActiveMeds = medsAsync.valueOrNull ?? const <MedicationItem>[];
    final scheduledMedsForDay = [
      for (final m in allActiveMeds)
        if (m.isScheduledForDate(_selectedDate))
          for (final t in m.scheduleTimes) (med: m, time: t),
    ]..sort((a, b) {
        final c = a.time.compareTo(b.time);
        return c != 0 ? c : a.med.name.compareTo(b.med.name);
      });
    final takenMedSlots = {for (final l in _medicationLogs) l.slotKey};
    final isToday = DaylogDateUtils.isToday(_selectedDate);
    final totalFoodKcal =
        _foodLogs.fold(0, (sum, item) => sum + item.totalCalories);
    final totalActivityMins =
        _activities.fold(0, (sum, item) => sum + item.durationMinutes);
    final totalBurnKcal =
        _activities.fold(0, (sum, item) => sum + item.effectiveCaloriesBurned);
    final hasHydration = _hydrationMl != null && _hydrationMl! > 0;
    final hasAnyDraftMetric = _mood != null ||
        _sleepMinutes != null ||
        hasHydration ||
        (_steps != null && _steps! > 0) ||
        (_screenTimeMinutes != null && _screenTimeMinutes! > 0) ||
        _pulseBpm != null ||
        _foodLogs.isNotEmpty ||
        _activities.isNotEmpty ||
        _readingLogs.isNotEmpty ||
        _medicationLogs.isNotEmpty ||
        _caffeineLogs.isNotEmpty ||
        _dayTags.isNotEmpty ||
        _completedHabitIds.isNotEmpty ||
        _weightKg != null ||
        _heightCm != null;
    final draftSectionsCount = [
      _mood != null,
      _sleepMinutes != null || _sleepQuality != null,
      hasHydration,
      (_steps != null && _steps! > 0) ||
          (_screenTimeMinutes != null && _screenTimeMinutes! > 0) ||
          _pulseBpm != null,
      _foodLogs.isNotEmpty,
      _activities.isNotEmpty,
      _readingLogs.isNotEmpty,
      _medicationLogs.isNotEmpty,
      _caffeineLogs.isNotEmpty,
      _dayTags.isNotEmpty,
      _completedHabitIds.isNotEmpty,
      _weightKg != null || _heightCm != null,
      _notesController.text.trim().isNotEmpty,
    ].where((filled) => filled).length;
    final showCheckin = _focusTab == _JournalFocusTab.all ||
        _focusTab == _JournalFocusTab.checkin;
    final showFood =
        _focusTab == _JournalFocusTab.all || _focusTab == _JournalFocusTab.food;
    final showActivity = _focusTab == _JournalFocusTab.all ||
        _focusTab == _JournalFocusTab.activity;
    final showReading = _focusTab == _JournalFocusTab.all ||
        _focusTab == _JournalFocusTab.reading;
    final showMedications = _focusTab == _JournalFocusTab.medications ||
        (_focusTab == _JournalFocusTab.all &&
            (scheduledMedsForDay.isNotEmpty || _medicationLogs.isNotEmpty));
    final showMore =
        _focusTab == _JournalFocusTab.all || _focusTab == _JournalFocusTab.more;

    final l10n = context.l10n;
    return PopScope(
      canPop: !widget.isStandalonePage || !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final discard = await _confirmDiscardUnsavedChanges();
        if (discard && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.isStandalonePage
                ? l10n.t('history_edit_entry')
                : l10n.t('journal_title'),
          ),
          actions: [
            if (prefs.smartLogEnabled)
              IconButton(
                onPressed: _saving
                    ? null
                    : () async {
                        final saved = await SmartLogSheet.show(
                          context,
                          dateKey: currentDateKey,
                        );
                        if (saved && mounted) {
                          await _loadDate(_selectedDate);
                          if (context.mounted) {
                            showDaylogFeedback(
                              context,
                              message: context.l10n.t('smart_log_saved_msg'),
                            );
                          }
                        }
                      },
                tooltip: l10n.t('smart_log_title'),
                icon: Icon(Icons.auto_awesome_rounded, color: scheme.primary),
              ),
            if (_existingRecord != null)
              IconButton(
                onPressed: _saving ? null : _deleteEntry,
                tooltip: l10n.t('journal_delete_entry'),
                icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
              ),
            const SizedBox(width: 4),
          ],
        ),
        body: _loading
            ? ExpressiveLoadingView(label: l10n.t('journal_loading'))
            : Form(
                key: _formKey,
                onChanged: () => _hasUnsavedChanges = true,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 112),
                  children: [
                    // Flat date navigation strip directly on canvas
                    Column(
                      children: [
                        Row(
                          children: [
                            IconButton(
                              onPressed: () => _stepDate(-1),
                              tooltip: l10n.t('journal_prev_day'),
                              icon: const Icon(Icons.chevron_left_rounded),
                            ),
                            Expanded(
                              child: InkWell(
                                onTap: _pickDate,
                                borderRadius: BorderRadius.circular(12),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: Column(
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.calendar_today_rounded,
                                            size: 14,
                                            color: scheme.primary,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            DaylogDateUtils.formatFriendlyDate(
                                              _selectedDate,
                                              todayLabel:
                                                  l10n.t('common_today'),
                                              yesterdayLabel:
                                                  l10n.t('common_yesterday'),
                                              locale: l10n.languageCode,
                                            ),
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        l10n.tf('journal_sections_progress', {
                                          'filled': draftSectionsCount,
                                        }),
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: isToday ? null : () => _stepDate(1),
                              tooltip: l10n.t('journal_next_day'),
                              icon: const Icon(Icons.chevron_right_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ExpressiveWavyProgress(
                          value: (draftSectionsCount / 6).clamp(0.0, 1.0),
                          height: 6,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Focused category tabs for easy, zero-scroll entry
                    SizedBox(
                      height: 42,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final tab in _JournalFocusTab.values)
                            Builder(
                              builder: (context) {
                                final tabTone = switch (tab) {
                                  _JournalFocusTab.all => null,
                                  _JournalFocusTab.checkin => waterTone,
                                  _JournalFocusTab.food => foodTone,
                                  _JournalFocusTab.activity => activityTone,
                                  _JournalFocusTab.reading => readingTone,
                                  _JournalFocusTab.medications => medsTone,
                                  _JournalFocusTab.more => habitsTone,
                                };
                                final selected = _focusTab == tab;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    selected: selected,
                                    showCheckmark: false,
                                    selectedColor: tabTone?.container,
                                    avatar: Icon(
                                      tab.icon,
                                      size: 16,
                                      color: selected
                                          ? (tabTone?.onContainer ??
                                              scheme.onSecondaryContainer)
                                          : (tabTone?.accent ??
                                              scheme.onSurfaceVariant),
                                    ),
                                    labelStyle:
                                        theme.textTheme.labelLarge?.copyWith(
                                      color: selected
                                          ? (tabTone?.onContainer ??
                                              scheme.onSecondaryContainer)
                                          : scheme.onSurface,
                                    ),
                                    label: Text(l10n.t(tab.labelKey)),
                                    onSelected: (_) {
                                      HapticFeedback.selectionClick();
                                      setState(() {
                                        _focusSlideDir =
                                            tab.index >= _focusTab.index
                                                ? 1
                                                : -1;
                                        _focusTab = tab;
                                      });
                                    },
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                    if (hasAnyDraftMetric) ...[
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            if (_mood != null) ...[
                              MetricPill(
                                icon: _mood!.icon,
                                label: l10n.moodLabel(_mood!),
                                backgroundColor: _mood!
                                    .accentColor(scheme)
                                    .withValues(alpha: 0.16),
                                foregroundColor: _mood!.accentColor(scheme),
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (_sleepMinutes != null) ...[
                              MetricPill(
                                icon: Icons.bedtime_rounded,
                                label: UnitConverter.formatSleepDuration(
                                  _sleepMinutes!,
                                ),
                                backgroundColor: sleepTone.container,
                                foregroundColor: sleepTone.onContainer,
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (hasHydration) ...[
                              MetricPill(
                                icon: Icons.water_drop_rounded,
                                label: UnitConverter.formatHydration(
                                  _hydrationMl!,
                                  prefs.hydrationUnit,
                                ),
                                backgroundColor: waterTone.container,
                                foregroundColor: waterTone.onContainer,
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (_foodLogs.isNotEmpty) ...[
                              MetricPill(
                                icon: Icons.restaurant_rounded,
                                label: '~$totalFoodKcal kcal in',
                                backgroundColor: foodTone.container,
                                foregroundColor: foodTone.onContainer,
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (_activities.isNotEmpty) ...[
                              MetricPill(
                                icon: Icons.directions_walk_rounded,
                                label:
                                    '${UnitConverter.formatActivityDuration(totalActivityMins)} · ~$totalBurnKcal kcal',
                                backgroundColor: activityTone.container,
                                foregroundColor: activityTone.onContainer,
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (_completedHabitIds.isNotEmpty) ...[
                              MetricPill(
                                icon: Icons.task_alt_rounded,
                                label:
                                    l10n.habitsCount(_completedHabitIds.length),
                                backgroundColor: habitsTone.container,
                                foregroundColor: habitsTone.onContainer,
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (_readingLogs.isNotEmpty) ...[
                              MetricPill(
                                icon: Icons.menu_book_rounded,
                                label: _readingLogs.length == 1
                                    ? l10n.tf('reading_page_of_total', {
                                        'page': _readingLogs.first.pageNumber,
                                        'total': _readingLogs.first.totalPages,
                                      })
                                    : l10n.booksCount(_readingLogs.length),
                                backgroundColor: readingTone.container,
                                foregroundColor: readingTone.onContainer,
                              ),
                              if (_medicationLogs.isNotEmpty)
                                const SizedBox(width: 8),
                            ],
                            if (_medicationLogs.isNotEmpty)
                              MetricPill(
                                icon: Icons.medication_rounded,
                                label: l10n.tf('med_today_progress', {
                                  'done': _medicationLogs.length,
                                  'total': scheduledMedsForDay.isNotEmpty
                                      ? scheduledMedsForDay.length
                                      : _medicationLogs.length,
                                }),
                                backgroundColor: medsTone.container,
                                foregroundColor: medsTone.onContainer,
                              ),
                          ],
                        ),
                      ),
                    ],

                    ExpressiveSlideSwitcher(
                      transitionDirection: _focusSlideDir,
                      child: Column(
                        key: ValueKey(_focusTab),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (showCheckin) ...[
                            const FlatSectionDivider(height: 24),

                            // Mood section (flat on canvas)
                            ExpressiveSurface(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      ExpressiveIconBadge(
                                        icon: Icons.mood_rounded,
                                        backgroundColor: moodTone.container,
                                        foregroundColor: moodTone.onContainer,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              l10n.t('journal_section_mood'),
                                              style:
                                                  theme.textTheme.titleMedium,
                                            ),
                                            Text(
                                              _mood != null
                                                  ? l10n.moodLabel(_mood!)
                                                  : l10n.t('common_optional'),
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                color: _mood != null
                                                    ? _mood!.accentColor(scheme)
                                                    : scheme.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (_mood != null)
                                        TextButton(
                                          onPressed: () => setState(() {
                                            _hasUnsavedChanges = true;
                                            _mood = null;
                                          }),
                                          child: Text(l10n.t('common_clear')),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  Row(
                                    children: [
                                      for (var i = 0;
                                          i < MoodLevel.values.length;
                                          i++) ...[
                                        Expanded(
                                          child: _MoodButton(
                                            level: MoodLevel.values[i],
                                            selected:
                                                _mood == MoodLevel.values[i],
                                            onTap: () {
                                              final target =
                                                  MoodLevel.values[i];
                                              setState(() {
                                                _hasUnsavedChanges = true;
                                                _mood = _mood == target
                                                    ? null
                                                    : target;
                                              });
                                            },
                                          ),
                                        ),
                                        if (i < MoodLevel.values.length - 1)
                                          const SizedBox(width: 6),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const FlatSectionDivider(height: 28),

                            // Day tags & physical/mental feelings
                            DayTagsSectionEditor(
                              selectedTags: _dayTags,
                              moduleTags: moduleBundle.dayTags,
                              onChanged: (next) async {
                                setState(() => _dayTags = next);
                                await _persistDayTagsImmediately();
                              },
                            ),
                            const FlatSectionDivider(height: 28),

                            // Sleep section (flat on canvas)
                            SleepSectionEditor(
                              sleepMinutes: _sleepMinutes,
                              sleepQuality: _sleepQuality,
                              onSleepMinutesChanged: (val) => setState(() {
                                _hasUnsavedChanges = true;
                                _sleepMinutes = val;
                              }),
                              onSleepQualityChanged: (val) => setState(() {
                                _hasUnsavedChanges = true;
                                _sleepQuality = val;
                              }),
                            ),
                            const FlatSectionDivider(height: 28),

                            // Hydration section (flat on canvas)
                            HydrationSectionEditor(
                              hydrationMl: _hydrationMl,
                              unit: prefs.hydrationUnit,
                              onHydrationChanged: (val) => setState(() {
                                _hasUnsavedChanges = true;
                                _hydrationMl = val;
                              }),
                            ),
                          ],
                          if (showFood) ...[
                            const FlatSectionDivider(height: 28),
                            // Food & Snacks section (flat on canvas)
                            ExpressiveSurface(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      ExpressiveIconBadge(
                                        icon: Icons.restaurant_rounded,
                                        backgroundColor: foodTone.container,
                                        foregroundColor: foodTone.onContainer,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              l10n.t('journal_section_food'),
                                              style:
                                                  theme.textTheme.titleMedium,
                                            ),
                                            Text(
                                              _foodLogs.isEmpty
                                                  ? l10n.t('journal_no_food')
                                                  : '${_foodLogs.length} · ~$totalFoodKcal kcal',
                                              style: AppTypography.tabular(
                                                theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                  color: _foodLogs.isNotEmpty
                                                      ? foodTone.accent
                                                      : scheme.onSurfaceVariant,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      FilledButton.tonalIcon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: foodTone.container,
                                          foregroundColor: foodTone.onContainer,
                                        ),
                                        onPressed: () => _addOrEditFoodLog(),
                                        icon: const Icon(Icons.add_rounded,
                                            size: 18),
                                        label: Text(l10n.t('common_add')),
                                      ),
                                    ],
                                  ),
                                  AnimatedSize(
                                    duration: DaylogMotion.resolveDuration(
                                      context,
                                      DaylogMotion.standard,
                                    ),
                                    curve: DaylogMotion.emphasizedDecelerate,
                                    alignment: Alignment.topCenter,
                                    child: _foodLogs.isNotEmpty
                                        ? Column(
                                            children: [
                                              const SizedBox(height: 12),
                                              for (var i = 0;
                                                  i < _foodLogs.length;
                                                  i++) ...[
                                                _FoodLogTile(
                                                  item: _foodLogs[i],
                                                  onEdit: () =>
                                                      _addOrEditFoodLog(
                                                    existing: _foodLogs[i],
                                                    index: i,
                                                  ),
                                                  onRemove: () async {
                                                    setState(() {
                                                      _foodLogs.removeAt(i);
                                                    });
                                                    await _persistFoodLogsImmediately();
                                                  },
                                                ),
                                                if (i < _foodLogs.length - 1)
                                                  const SizedBox(height: 8),
                                              ],
                                            ],
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (showCheckin || showFood) ...[
                            const FlatSectionDivider(height: 28),
                            CaffeineSectionEditor(
                              logs: _caffeineLogs,
                              moduleDrinks: moduleBundle.caffeineDrinks,
                              onChanged: (next) async {
                                setState(() => _caffeineLogs = next);
                                await _persistCaffeineImmediately();
                              },
                            ),
                          ],
                          if (showActivity) ...[
                            const FlatSectionDivider(height: 28),
                            // Physical Activity section (flat on canvas)
                            ExpressiveSurface(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      ExpressiveIconBadge(
                                        icon: Icons.directions_walk_rounded,
                                        backgroundColor: activityTone.container,
                                        foregroundColor:
                                            activityTone.onContainer,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              l10n.t(
                                                  'journal_section_activity'),
                                              style:
                                                  theme.textTheme.titleMedium,
                                            ),
                                            Text(
                                              _activities.isEmpty
                                                  ? l10n
                                                      .t('journal_no_activity')
                                                  : '${UnitConverter.formatActivityDuration(totalActivityMins)} · ~$totalBurnKcal kcal',
                                              style: AppTypography.tabular(
                                                theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                  color: _activities.isNotEmpty
                                                      ? activityTone.accent
                                                      : scheme.onSurfaceVariant,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton.filledTonal(
                                        tooltip: l10n.t('breath_manual_title'),
                                        style: IconButton.styleFrom(
                                          backgroundColor:
                                              SectionColors.hydration(
                                            theme.brightness,
                                          ).container,
                                          foregroundColor:
                                              SectionColors.hydration(
                                            theme.brightness,
                                          ).onContainer,
                                        ),
                                        onPressed: _logManualBreathing,
                                        icon: const Icon(
                                          Icons.air_rounded,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      FilledButton.tonalIcon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              activityTone.container,
                                          foregroundColor:
                                              activityTone.onContainer,
                                        ),
                                        onPressed: () => _addOrEditActivity(),
                                        icon: const Icon(Icons.add_rounded,
                                            size: 18),
                                        label: Text(l10n.t('common_add')),
                                      ),
                                    ],
                                  ),
                                  AnimatedSize(
                                    duration: DaylogMotion.resolveDuration(
                                      context,
                                      DaylogMotion.standard,
                                    ),
                                    curve: DaylogMotion.emphasizedDecelerate,
                                    alignment: Alignment.topCenter,
                                    child: _activities.isNotEmpty
                                        ? Column(
                                            children: [
                                              const SizedBox(height: 12),
                                              for (var i = 0;
                                                  i < _activities.length;
                                                  i++) ...[
                                                _ActivityTile(
                                                  item: _activities[i],
                                                  onEdit: () =>
                                                      _addOrEditActivity(
                                                    existing: _activities[i],
                                                    index: i,
                                                  ),
                                                  onRemove: () async {
                                                    setState(() {
                                                      _activities.removeAt(i);
                                                    });
                                                    await _persistActivitiesImmediately();
                                                  },
                                                ),
                                                if (i < _activities.length - 1)
                                                  const SizedBox(height: 8),
                                              ],
                                            ],
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                  const SizedBox(height: 14),
                                  _buildStepsJournalRow(
                                    context: context,
                                    activityTone: activityTone,
                                  ),
                                  const SizedBox(height: 8),
                                  _buildPulseJournalRow(
                                    context: context,
                                    pulseTone: SectionColors.notes(brightness),
                                  ),
                                  const SizedBox(height: 8),
                                  _buildScreenTimeJournalRow(
                                    context: context,
                                    sleepTone: sleepTone,
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if ((showFood || showActivity) &&
                              (_foodLogs.isNotEmpty ||
                                  _activities.isNotEmpty)) ...[
                            const SizedBox(height: 12),
                            DailyEnergyEstimateCard(
                              intakeKcal: totalFoodKcal,
                              burnedKcal: totalBurnKcal,
                            ),
                          ],
                          if (showReading) ...[
                            const FlatSectionDivider(height: 28),
                            ReadingJournalSection(
                              books: booksAsync.valueOrNull ?? const [],
                              todayLogs: _readingLogs,
                              latestPageByBook: latestBookPages,
                              onAddBook: _addBook,
                              onEditBook: _editBook,
                              onArchiveBook: _archiveBook,
                              onDeleteBook: _deleteBook,
                              onLogPage: _logBookPage,
                              onClearTodayLog: _clearBookTodayLog,
                            ),
                          ],
                          if (showMedications) ...[
                            const FlatSectionDivider(height: 28),
                            ExpressiveSurface(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      ExpressiveIconBadge(
                                        icon: Icons.medication_rounded,
                                        backgroundColor: medsTone.container,
                                        foregroundColor: medsTone.onContainer,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              l10n.t('med_title'),
                                              style:
                                                  theme.textTheme.titleMedium,
                                            ),
                                            Text(
                                              scheduledMedsForDay.isEmpty
                                                  ? l10n.t('med_none_today')
                                                  : l10n.tf(
                                                      'med_today_progress',
                                                      {
                                                        'done':
                                                            scheduledMedsForDay
                                                                .where(
                                                                  (s) => takenMedSlots
                                                                      .contains(
                                                                    '${s.med.id}@${s.time}',
                                                                  ),
                                                                )
                                                                .length,
                                                        'total':
                                                            scheduledMedsForDay
                                                                .length,
                                                      },
                                                    ),
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                color: _medicationLogs
                                                        .isNotEmpty
                                                    ? medsTone.accent
                                                    : scheme.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      TextButton.icon(
                                        onPressed: () =>
                                            MedicationEditorSheet.show(context),
                                        icon: const Icon(
                                          Icons.add_rounded,
                                          size: 18,
                                        ),
                                        label: Text(l10n.t('common_add')),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  if (scheduledMedsForDay.isEmpty)
                                    Text(
                                      l10n.t('med_journal_empty_hint'),
                                      style: theme.textTheme.bodySmall,
                                    )
                                  else
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        for (final slot in scheduledMedsForDay)
                                          Builder(
                                            builder: (context) {
                                              final key =
                                                  '${slot.med.id}@${slot.time}';
                                              final taken =
                                                  takenMedSlots.contains(key);
                                              return FilterChip(
                                                selected: taken,
                                                selectedColor:
                                                    medsTone.container,
                                                checkmarkColor:
                                                    medsTone.onContainer,
                                                labelStyle: theme
                                                    .textTheme.labelLarge
                                                    ?.copyWith(
                                                  color: taken
                                                      ? medsTone.onContainer
                                                      : scheme.onSurface,
                                                ),
                                                label: Text(
                                                  slot.med.dosage != null &&
                                                          slot.med.dosage!
                                                              .isNotEmpty
                                                      ? '${slot.time} · ${slot.med.name} (${slot.med.dosage})'
                                                      : '${slot.time} · ${slot.med.name}',
                                                ),
                                                onSelected: (selected) {
                                                  HapticFeedback
                                                      .selectionClick();
                                                  setState(() {
                                                    _hasUnsavedChanges = true;
                                                    _medicationLogs.removeWhere(
                                                      (l) => l.slotKey == key,
                                                    );
                                                    if (selected) {
                                                      _medicationLogs.add(
                                                        MedicationLogItem(
                                                          medicationId:
                                                              slot.med.id,
                                                          medicationName:
                                                              slot.med.name,
                                                          dosage:
                                                              slot.med.dosage,
                                                          scheduledTime:
                                                              slot.time,
                                                          takenAt:
                                                              DateTime.now(),
                                                        ),
                                                      );
                                                    }
                                                  });
                                                },
                                              );
                                            },
                                          ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ],
                          if (showMore) ...[
                            const FlatSectionDivider(height: 28),

                            // Daily Habits section (flat on canvas)
                            ExpressiveSurface(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      ExpressiveIconBadge(
                                        icon: Icons.task_alt_rounded,
                                        backgroundColor: habitsTone.container,
                                        foregroundColor: habitsTone.onContainer,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              l10n.t('journal_section_habits'),
                                              style:
                                                  theme.textTheme.titleMedium,
                                            ),
                                            Text(
                                              _completedHabitIds.isEmpty
                                                  ? l10n.t('common_optional')
                                                  : l10n.habitsCount(
                                                      _completedHabitIds.length,
                                                    ),
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                color: _completedHabitIds
                                                        .isNotEmpty
                                                    ? habitsTone.accent
                                                    : scheme.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      TextButton.icon(
                                        onPressed: _promptNewHabit,
                                        icon: const Icon(Icons.add_rounded,
                                            size: 18),
                                        label: Text(l10n.t('common_add')),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  habitsAsync.when(
                                    loading: () =>
                                        const LinearProgressIndicator(),
                                    error: (e, _) =>
                                        Text(l10n.t('setup_habits_error')),
                                    data: (habits) {
                                      if (habits.isEmpty) {
                                        return Text(
                                          l10n.t('journal_no_habits'),
                                          style: theme.textTheme.bodySmall,
                                        );
                                      }
                                      return Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          for (final habit in habits)
                                            FilterChip(
                                              selected: _completedHabitIds
                                                  .contains(habit.id),
                                              selectedColor:
                                                  habitsTone.container,
                                              checkmarkColor:
                                                  habitsTone.onContainer,
                                              avatar: Icon(
                                                habit.icon,
                                                size: 18,
                                                color: _completedHabitIds
                                                        .contains(habit.id)
                                                    ? habitsTone.onContainer
                                                    : habitsTone.accent,
                                              ),
                                              labelStyle: theme
                                                  .textTheme.labelLarge
                                                  ?.copyWith(
                                                color: _completedHabitIds
                                                        .contains(habit.id)
                                                    ? habitsTone.onContainer
                                                    : scheme.onSurface,
                                              ),
                                              label: Text(habit.name),
                                              onSelected: (selected) {
                                                HapticFeedback.selectionClick();
                                                setState(() {
                                                  _hasUnsavedChanges = true;
                                                  if (selected) {
                                                    _completedHabitIds
                                                        .add(habit.id);
                                                  } else {
                                                    _completedHabitIds
                                                        .remove(habit.id);
                                                  }
                                                });
                                              },
                                            ),
                                        ],
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const FlatSectionDivider(height: 28),

                            // Body Measurements (flat on canvas)
                            BodyMeasurementsSectionEditor(
                              expanded: _showMeasurements,
                              onToggleExpanded: () => setState(
                                () => _showMeasurements = !_showMeasurements,
                              ),
                              weightKg: _weightKg,
                              heightCm: _heightCm,
                              previousWeight: previousBody.previousWeight,
                              previousHeight: previousBody.previousHeight,
                              weightUnit: prefs.weightUnit,
                              heightUnit: prefs.heightUnit,
                              onWeightChanged: (val) => setState(() {
                                _hasUnsavedChanges = true;
                                _weightKg = val;
                              }),
                              onHeightChanged: (val) => setState(() {
                                _hasUnsavedChanges = true;
                                _heightCm = val;
                              }),
                            ),
                            if (prefs.weightGoalEnabled &&
                                _weightKg != null) ...[
                              const SizedBox(height: 12),
                              Builder(
                                builder: (context) {
                                  final existingAll = ref
                                          .watch(allRecordsProvider)
                                          .valueOrNull ??
                                      const <DailyRecord>[];
                                  final now = DateTime.now();
                                  final merged = <DailyRecord>[
                                    for (final r in existingAll)
                                      if (r.dateKey != currentDateKey) r,
                                    DailyRecord(
                                      id: _existingRecord?.id,
                                      dateKey: currentDateKey,
                                      weightKg: _weightKg,
                                      heightCm: _heightCm,
                                      createdAt:
                                          _existingRecord?.createdAt ?? now,
                                      updatedAt: now,
                                    ),
                                  ];
                                  final projection =
                                      WeightGoalCalculator.calculate(
                                    prefs: prefs,
                                    records: merged,
                                    now: _selectedDate,
                                  );
                                  if (!projection.isActive) {
                                    return const SizedBox.shrink();
                                  }
                                  return WeightGoalProjectionCard(
                                    projection: projection,
                                    prefs: prefs,
                                    compact: true,
                                    onConfigure: () =>
                                        WeightGoalSheet.show(context),
                                  );
                                },
                              ),
                            ],
                            const FlatSectionDivider(height: 28),

                            // Personal notes (flat on canvas)
                            ExpressiveSurface(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      ExpressiveIconBadge(
                                        icon: Icons.notes_rounded,
                                        backgroundColor: notesTone.container,
                                        foregroundColor: notesTone.onContainer,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              l10n.t('journal_section_notes'),
                                              style:
                                                  theme.textTheme.titleMedium,
                                            ),
                                            Text(
                                              l10n.t('common_optional'),
                                              style: theme.textTheme.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    controller: _notesController,
                                    maxLines: 5,
                                    minLines: 3,
                                    textCapitalization:
                                        TextCapitalization.sentences,
                                    decoration: InputDecoration(
                                      hintText: l10n.t('journal_notes_hint'),
                                    ),
                                    validator: DaylogValidators.validateNotes,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        bottomNavigationBar: _loading
            ? null
            : SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    border: Border(
                      top: BorderSide(
                        color: scheme.outlineVariant.withValues(alpha: 0.25),
                      ),
                    ),
                  ),
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: scheme.onPrimary,
                            ),
                          )
                        : const Icon(Icons.check_rounded),
                    label: Text(l10n.t('journal_save_entry')),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildStepsJournalRow({
    required BuildContext context,
    required CategoryTone activityTone,
  }) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final stepStatus = ref.watch(stepCounterProvider);
    final isToday = DaylogDateUtils.isToday(_selectedDate);
    final autoSteps =
        (isToday && stepStatus.todaySteps > 0) ? stepStatus.todaySteps : 0;
    final displaySteps = _stepsManuallyEdited
        ? (_steps ?? 0)
        : (isToday ? math.max(_steps ?? 0, autoSteps) : (_steps ?? 0));
    final showingAuto = isToday &&
        !_stepsManuallyEdited &&
        (stepStatus.isActivelyTracking ||
            (autoSteps > 0 && autoSteps >= (_steps ?? 0)));

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _editStepsDialog(displaySteps > 0 ? displaySteps : null),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(
              Icons.directions_walk_rounded,
              size: 18,
              color: activityTone.accent,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          displaySteps > 0
                              ? '${UnitConverter.formatStepsCount(displaySteps)} ${l10n.t('steps_unit')}'
                              : l10n.t('steps_title'),
                          style: AppTypography.tabular(
                            theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (showingAuto) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: activityTone.container,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            l10n.t('journal_auto_badge'),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: activityTone.onContainer,
                              fontWeight: FontWeight.w700,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    showingAuto
                        ? l10n.t('steps_journal_auto_note')
                        : l10n.t('journal_steps_tap_add'),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: l10n.t('steps_title'),
              icon: Icon(
                Icons.sensors_rounded,
                size: 18,
                color: activityTone.accent,
              ),
              onPressed: () => context.go('/more/steps'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPulseJournalRow({
    required BuildContext context,
    required CategoryTone pulseTone,
  }) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final displayBpm = _pulseBpm;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: _editPulseDialog,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(
              Icons.favorite_rounded,
              size: 18,
              color: pulseTone.accent,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayBpm != null
                        ? '${l10n.t('pulse_bpm_label')}: $displayBpm BPM'
                        : l10n.t('pulse_title'),
                    style: AppTypography.tabular(
                      theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    l10n.t('journal_pulse_tap_add'),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                foregroundColor: pulseTone.accent,
              ),
              onPressed: () => context.go('/more/pulse'),
              child: Text(l10n.t('journal_pulse_measure_short')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScreenTimeJournalRow({
    required BuildContext context,
    required CategoryTone sleepTone,
  }) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final stStatus = ref.watch(screenTimeProvider);
    final isToday = DaylogDateUtils.isToday(_selectedDate);
    final autoMins =
        (isToday && stStatus.todayMinutes > 0) ? stStatus.todayMinutes : 0;
    final displayMins = _screenTimeManuallyEdited
        ? (_screenTimeMinutes ?? 0)
        : (isToday
            ? math.max(_screenTimeMinutes ?? 0, autoMins)
            : (_screenTimeMinutes ?? 0));
    final showingAuto = isToday &&
        !_screenTimeManuallyEdited &&
        (stStatus.isActivelyTracking ||
            (autoMins > 0 && autoMins >= (_screenTimeMinutes ?? 0)));

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _editScreenTimeDialog(displayMins > 0 ? displayMins : null),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(
              Icons.phone_android_rounded,
              size: 18,
              color: sleepTone.accent,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          displayMins > 0
                              ? '${l10n.t('st_title')}: ${UnitConverter.formatSleepDuration(displayMins)}'
                              : l10n.t('st_title'),
                          style: AppTypography.tabular(
                            theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (showingAuto) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: sleepTone.container,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            l10n.t('journal_auto_badge'),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: sleepTone.onContainer,
                              fontWeight: FontWeight.w700,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    showingAuto
                        ? l10n.t('st_journal_auto_note')
                        : l10n.t('journal_st_tap_add'),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: l10n.t('st_title'),
              icon: Icon(
                Icons.bar_chart_rounded,
                size: 18,
                color: sleepTone.accent,
              ),
              onPressed: () => context.go('/more/screen-time'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editStepsDialog(int? initialSteps) async {
    final result = await showDialog<({bool cleared, int? steps})>(
      context: context,
      builder: (_) => _StepsEditDialog(initialSteps: initialSteps),
    );
    if (result != null && mounted) {
      setState(() {
        _steps = result.cleared ? null : result.steps;
        _stepsManuallyEdited = true;
        _hasUnsavedChanges = true;
      });
    }
  }

  Future<void> _editPulseDialog() async {
    final result = await showDialog<({bool cleared, int? bpm})>(
      context: context,
      builder: (_) => _PulseEditDialog(initialBpm: _pulseBpm),
    );
    if (result != null && mounted) {
      setState(() {
        _pulseBpm = result.cleared ? null : result.bpm;
        _pulseManuallyEdited = true;
        _hasUnsavedChanges = true;
      });
    }
  }

  Future<void> _editScreenTimeDialog(int? initialMinutes) async {
    final result = await showDialog<({bool cleared, int? minutes})>(
      context: context,
      builder: (_) => _ScreenTimeEditDialog(initialMinutes: initialMinutes),
    );
    if (result != null && mounted) {
      setState(() {
        _screenTimeMinutes = result.cleared ? null : result.minutes;
        _screenTimeManuallyEdited = true;
        _hasUnsavedChanges = true;
      });
    }
  }
}

class _StepsEditDialog extends StatefulWidget {
  const _StepsEditDialog({required this.initialSteps});

  final int? initialSteps;

  @override
  State<_StepsEditDialog> createState() => _StepsEditDialogState();
}

class _StepsEditDialogState extends State<_StepsEditDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final init = widget.initialSteps;
    _controller = TextEditingController(
      text: init != null && init > 0 ? '$init' : '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.t('journal_steps_edit_title')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: InputDecoration(
              labelText: l10n.t('steps_title'),
              suffixText: l10n.t('steps_unit'),
              errorText: _errorText,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final delta in const [1000, 2500, 5000])
                ActionChip(
                  label: Text(
                    '+${delta ~/ 1000 == delta / 1000 ? '${delta ~/ 1000}k' : '${(delta / 1000).toStringAsFixed(1)}k'}',
                  ),
                  onPressed: () {
                    final cur = int.tryParse(_controller.text.trim()) ?? 0;
                    final next =
                        (cur + delta).clamp(0, DaylogValidators.maxSteps);
                    setState(() {
                      _controller.text = '$next';
                      _errorText = null;
                    });
                  },
                ),
            ],
          ),
        ],
      ),
      actions: [
        if (widget.initialSteps != null && widget.initialSteps! > 0)
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop((cleared: true, steps: null)),
            child: Text(l10n.t('common_clear')),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.t('common_cancel')),
        ),
        FilledButton(
          onPressed: () {
            final raw = _controller.text.trim();
            if (raw.isEmpty) {
              Navigator.of(context).pop((cleared: true, steps: null));
              return;
            }
            final parsed = int.tryParse(raw);
            if (parsed == null || !DaylogValidators.isValidSteps(parsed)) {
              setState(() => _errorText = '0 – ${DaylogValidators.maxSteps}');
              return;
            }
            Navigator.of(context).pop(
              (cleared: parsed == 0, steps: parsed == 0 ? null : parsed),
            );
          },
          child: Text(l10n.t('common_save')),
        ),
      ],
    );
  }
}

class _PulseEditDialog extends StatefulWidget {
  const _PulseEditDialog({required this.initialBpm});

  final int? initialBpm;

  @override
  State<_PulseEditDialog> createState() => _PulseEditDialogState();
}

class _PulseEditDialogState extends State<_PulseEditDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialBpm != null ? '${widget.initialBpm}' : '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.t('pulse_manual_title')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.t('pulse_manual_sub'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: InputDecoration(
              labelText: l10n.t('pulse_bpm_label'),
              suffixText: 'BPM',
              errorText: _errorText,
            ),
          ),
        ],
      ),
      actions: [
        if (widget.initialBpm != null)
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop((cleared: true, bpm: null)),
            child: Text(l10n.t('common_clear')),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.t('common_cancel')),
        ),
        FilledButton(
          onPressed: () {
            final raw = _controller.text.trim();
            if (raw.isEmpty) {
              Navigator.of(context).pop((cleared: true, bpm: null));
              return;
            }
            final parsed = int.tryParse(raw);
            if (parsed == null || !DaylogValidators.isValidPulseBpm(parsed)) {
              setState(() => _errorText = l10n.t('pulse_invalid_range'));
              return;
            }
            Navigator.of(context).pop((cleared: false, bpm: parsed));
          },
          child: Text(l10n.t('common_save')),
        ),
      ],
    );
  }
}

class _ScreenTimeEditDialog extends StatefulWidget {
  const _ScreenTimeEditDialog({required this.initialMinutes});

  final int? initialMinutes;

  @override
  State<_ScreenTimeEditDialog> createState() => _ScreenTimeEditDialogState();
}

class _ScreenTimeEditDialogState extends State<_ScreenTimeEditDialog> {
  late final TextEditingController _hoursCtrl;
  late final TextEditingController _minsCtrl;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final init = widget.initialMinutes;
    final initH = init != null ? init ~/ 60 : 0;
    final initM = init != null ? init % 60 : 0;
    _hoursCtrl = TextEditingController(
      text: (init != null && initH > 0) ? '$initH' : '',
    );
    _minsCtrl = TextEditingController(
      text: (init != null && (initM > 0 || initH == 0)) ? '$initM' : '',
    );
  }

  @override
  void dispose() {
    _hoursCtrl.dispose();
    _minsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.t('journal_st_edit_title')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _hoursCtrl,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: l10n.t('journal_hours_label'),
                    suffixText: 'h',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _minsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.t('journal_minutes_label'),
                    suffixText: 'm',
                  ),
                ),
              ),
            ],
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _errorText!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        if (widget.initialMinutes != null && widget.initialMinutes! > 0)
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop((cleared: true, minutes: null)),
            child: Text(l10n.t('common_clear')),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.t('common_cancel')),
        ),
        FilledButton(
          onPressed: () {
            final hRaw = _hoursCtrl.text.trim();
            final mRaw = _minsCtrl.text.trim();
            if (hRaw.isEmpty && mRaw.isEmpty) {
              Navigator.of(context).pop((cleared: true, minutes: null));
              return;
            }
            final h = hRaw.isEmpty ? 0 : int.tryParse(hRaw);
            final m = mRaw.isEmpty ? 0 : int.tryParse(mRaw);
            if (h == null || m == null || h < 0 || m < 0 || m >= 60) {
              setState(() => _errorText = '0h 0m – 24h 0m');
              return;
            }
            final total = h * 60 + m;
            if (!DaylogValidators.isValidScreenTimeMinutes(total)) {
              setState(() => _errorText = '0h 0m – 24h 0m');
              return;
            }
            Navigator.of(context).pop(
              (cleared: total == 0, minutes: total == 0 ? null : total),
            );
          },
          child: Text(l10n.t('common_save')),
        ),
      ],
    );
  }
}

class _MoodButton extends StatelessWidget {
  const _MoodButton({
    required this.level,
    required this.selected,
    required this.onTap,
  });

  final MoodLevel level;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = level.accentColor(scheme);

    final duration = DaylogMotion.resolveDuration(
      context,
      DaylogMotion.quick,
    );

    return ExpressiveTapScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: duration,
        curve: DaylogMotion.springFluid,
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.2)
              : scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: selected ? 1.12 : 1.0,
                duration: duration,
                curve: DaylogMotion.springPop,
                child: Icon(
                  level.icon,
                  size: 25,
                  color: selected ? accent : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                context.l10n.moodLabel(level),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: selected ? accent : scheme.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({
    required this.item,
    required this.onEdit,
    required this.onRemove,
  });

  final ActivityItem item;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final l10n = context.l10n;
    final subtitleParts = <String>[
      UnitConverter.formatActivityDuration(item.durationMinutes),
      '~${item.effectiveCaloriesBurned} kcal',
      if (item.intensity != null) l10n.activityIntensityLabel(item.intensity!),
      if (item.note != null && item.note!.isNotEmpty) item.note!,
    ];

    return Material(
      color: scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: SectionColors.activity(theme.brightness).container,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  item.type.icon,
                  size: 20,
                  color: SectionColors.activity(theme.brightness).onContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.activityTypeLabel(item.type),
                        style: theme.textTheme.titleSmall
                            ?.copyWith(color: scheme.onSurface)),
                    const SizedBox(height: 2),
                    Text(
                      subtitleParts.join(' · '),
                      style: AppTypography.tabular(theme.textTheme.bodySmall),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onRemove,
                tooltip: 'Remove activity',
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FoodLogTile extends StatelessWidget {
  const _FoodLogTile({
    required this.item,
    required this.onEdit,
    required this.onRemove,
  });

  final FoodLogItem item;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final subtitleParts = <String>[
      '${item.formattedServings} ${item.servingLabel}',
      '~${item.totalCalories} kcal',
      if (item.note != null && item.note!.isNotEmpty) item.note!,
    ];

    return Material(
      color: scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: SectionColors.food(theme.brightness).container,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.restaurant_menu_rounded,
                  size: 19,
                  color: SectionColors.food(theme.brightness).onContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.foodName,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(color: scheme.onSurface),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitleParts.join(' · '),
                      style: AppTypography.tabular(theme.textTheme.bodySmall),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onRemove,
                tooltip: 'Remove food',
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewHabitDialog extends ConsumerStatefulWidget {
  const _NewHabitDialog();

  @override
  ConsumerState<_NewHabitDialog> createState() => _NewHabitDialogState();
}

class _NewHabitDialogState extends ConsumerState<_NewHabitDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String _selectedIcon = 'check';
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final id = await ref.read(journalRepositoryProvider).createHabit(
            name: _nameController.text.trim(),
            iconKey: _selectedIcon,
          );
      if (mounted) Navigator.of(context).pop(id);
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.t('setup_new_habit_dialog_title')),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _nameController,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.t('setup_new_habit_label'),
                hintText: l10n.t('setup_new_habit_hint'),
              ),
              validator: DaylogValidators.validateHabitName,
            ),
            const SizedBox(height: 14),
            Text(
              'Icon',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in HabitDefinition.availableIcons.entries)
                  ChoiceChip(
                    selected: _selectedIcon == entry.key,
                    showCheckmark: false,
                    label: Icon(entry.value, size: 18),
                    onSelected: (_) => setState(
                      () => _selectedIcon = entry.key,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.t('common_cancel')),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(l10n.t('common_add')),
        ),
      ],
    );
  }
}
