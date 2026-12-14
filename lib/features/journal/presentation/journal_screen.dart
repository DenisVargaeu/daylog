import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/section_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/models/book_item.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/food_item.dart';
import '../../../shared/models/mood_level.dart';
import '../../../shared/models/sleep_quality.dart';
import '../../../shared/models/user_preferences.dart';
import '../../../shared/widgets/estimate_disclaimer_banner.dart';
import '../../../shared/widgets/expressive_loading_screen.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../../shared/widgets/expressive_transitions.dart';
import '../../../shared/widgets/metric_pill.dart';
import '../data/journal_repository.dart';
import '../../settings/data/preferences_repository.dart';
import 'widgets/activity_editor_sheet.dart';
import 'widgets/food_picker_sheet.dart';
import 'widgets/reading_journal_section.dart';
import 'widgets/sleep_picker_section.dart';

enum _JournalFocusTab {
  all('journal_tab_all', Icons.apps_rounded),
  checkin('journal_tab_checkin', Icons.mood_outlined),
  food('journal_tab_food', Icons.restaurant_outlined),
  activity('journal_tab_activity', Icons.directions_walk_rounded),
  reading('journal_tab_reading', Icons.menu_book_rounded),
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
  List<ActivityItem> _activities = [];
  List<FoodLogItem> _foodLogs = [];
  Set<int> _completedHabitIds = {};
  List<BookReadingLogItem> _readingLogs = [];

  final _hydrationController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightCmController = TextEditingController();
  final _heightFeetController = TextEditingController();
  final _heightInchesController = TextEditingController();
  final _notesController = TextEditingController();

  // Keep track of the units currently reflected inside text fields so changing
  // units in Settings converts any unsaved input cleanly.
  late UserPreferences _loadedPrefs;
  bool _prefsInitialized = false;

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
    _hydrationController.dispose();
    _weightController.dispose();
    _heightCmController.dispose();
    _heightFeetController.dispose();
    _heightInchesController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadDate(DateTime date) async {
    final normalized = DaylogDateUtils.dateOnly(date);
    setState(() {
      _selectedDate = normalized;
      _loading = true;
    });

    final prefs = ref.read(userPreferencesProvider);
    _loadedPrefs = prefs;
    _prefsInitialized = true;

    try {
      final dateKey = DaylogDateUtils.toDateKey(normalized);
      final record =
          await ref.read(journalRepositoryProvider).getRecordByDateKey(dateKey);
      if (!mounted) return;
      _applyRecordToForm(record, prefs);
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

  void _applyRecordToForm(DailyRecord? record, UserPreferences prefs) {
    _existingRecord = record;
    _loadedUpdatedAt = record?.updatedAt;
    _hasUnsavedChanges = false;
    _mood = record?.mood;
    _sleepMinutes = record?.sleepMinutes;
    _sleepQuality = record?.sleepQuality;
    _activities = List<ActivityItem>.from(record?.activities ?? const []);
    _foodLogs = List<FoodLogItem>.from(record?.foodLogs ?? const []);
    _completedHabitIds = Set<int>.from(record?.completedHabitIds ?? const {});
    _readingLogs = List<BookReadingLogItem>.from(
      record?.readingLogs ?? const [],
    );

    if (record?.hydrationMl != null && record!.hydrationMl! > 0) {
      final display = UnitConverter.hydrationFromMl(
        record.hydrationMl!,
        prefs.hydrationUnit,
      );
      _hydrationController.text = prefs.hydrationUnit == HydrationUnit.ml
          ? display.round().toString()
          : display.toStringAsFixed(1);
    } else {
      _hydrationController.clear();
    }

    if (record?.weightKg != null) {
      final display =
          UnitConverter.weightFromKg(record!.weightKg!, prefs.weightUnit);
      _weightController.text = display.toStringAsFixed(1);
    } else {
      _weightController.clear();
    }

    if (record?.heightCm != null) {
      _heightCmController.text = record!.heightCm!.toStringAsFixed(
        record.heightCm! % 1 == 0 ? 0 : 1,
      );
      final fi = UnitConverter.cmToFeetInches(record.heightCm!);
      _heightFeetController.text = fi.feet.toString();
      _heightInchesController.text = fi.inches % 1 == 0
          ? fi.inches.toInt().toString()
          : fi.inches.toStringAsFixed(1);
    } else {
      _heightCmController.clear();
      _heightFeetController.clear();
      _heightInchesController.clear();
    }

    _notesController.text = record?.notes ?? '';
    _showMeasurements = record?.weightKg != null || record?.heightCm != null;

    setState(() {
      _loading = false;
    });
  }

  void _syncUnitPreferenceChanges(UserPreferences nextPrefs) {
    if (!_prefsInitialized || _loading) return;
    if (_loadedPrefs.weightUnit != nextPrefs.weightUnit) {
      final raw = _weightController.text.trim().replaceAll(',', '.');
      final val = double.tryParse(raw);
      if (val != null) {
        final kg = UnitConverter.weightToKg(val, _loadedPrefs.weightUnit);
        _weightController.text =
            UnitConverter.weightFromKg(kg, nextPrefs.weightUnit)
                .toStringAsFixed(1);
      }
    }
    if (_loadedPrefs.hydrationUnit != nextPrefs.hydrationUnit) {
      final raw = _hydrationController.text.trim().replaceAll(',', '.');
      final val = double.tryParse(raw);
      if (val != null) {
        final ml = UnitConverter.hydrationToMl(val, _loadedPrefs.hydrationUnit);
        final next = UnitConverter.hydrationFromMl(ml, nextPrefs.hydrationUnit);
        _hydrationController.text = nextPrefs.hydrationUnit == HydrationUnit.ml
            ? next.round().toString()
            : next.toStringAsFixed(1);
      }
    }
    if (_loadedPrefs.heightUnit != nextPrefs.heightUnit) {
      if (_loadedPrefs.heightUnit == HeightUnit.cm) {
        final cm = double.tryParse(
          _heightCmController.text.trim().replaceAll(',', '.'),
        );
        if (cm != null) {
          final fi = UnitConverter.cmToFeetInches(cm);
          _heightFeetController.text = fi.feet.toString();
          _heightInchesController.text = fi.inches % 1 == 0
              ? fi.inches.toInt().toString()
              : fi.inches.toStringAsFixed(1);
        }
      } else {
        final feet = int.tryParse(_heightFeetController.text.trim());
        final inches = double.tryParse(
              _heightInchesController.text.trim().replaceAll(',', '.'),
            ) ??
            0;
        if (feet != null) {
          final cm = UnitConverter.feetInchesToCm(feet, inches);
          _heightCmController.text = cm.toStringAsFixed(1);
        }
      }
    }
    _loadedPrefs = nextPrefs;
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

  void _incrementHydration(int deltaMl, HydrationUnit unit) {
    final raw = _hydrationController.text.trim().replaceAll(',', '.');
    final currentDisplay = double.tryParse(raw) ?? 0;
    final currentMl = UnitConverter.hydrationToMl(currentDisplay, unit);
    final nextMl =
        (currentMl + deltaMl).clamp(0, DaylogValidators.maxHydrationMl);
    final nextDisplay = UnitConverter.hydrationFromMl(nextMl, unit);
    setState(() {
      _hasUnsavedChanges = true;
      _hydrationController.text = unit == HydrationUnit.ml
          ? nextDisplay.round().toString()
          : nextDisplay.toStringAsFixed(1);
    });
  }

  Future<void> _addOrEditActivity({ActivityItem? existing, int? index}) async {
    final result = await ActivityEditorSheet.show(context, initial: existing);
    if (result == null) return;
    setState(() {
      _hasUnsavedChanges = true;
      if (index != null) {
        _activities[index] = result;
      } else {
        _activities.add(result);
      }
    });
  }

  Future<void> _addOrEditFoodLog({FoodLogItem? existing, int? index}) async {
    final result = await FoodPickerSheet.show(context, initial: existing);
    if (result == null) return;
    setState(() {
      _hasUnsavedChanges = true;
      if (index != null) {
        _foodLogs[index] = result;
      } else {
        _foodLogs.add(result);
      }
    });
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
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.l10n.t('journal_fix_fields')),
          ),
        );
      return;
    }

    final prefs = ref.read(userPreferencesProvider);

    // Parse optional hydration
    int? hydrationMl;
    final hydrationRaw = _hydrationController.text.trim().replaceAll(',', '.');
    if (hydrationRaw.isNotEmpty) {
      final parsed = double.parse(hydrationRaw);
      final converted =
          UnitConverter.hydrationToMl(parsed, prefs.hydrationUnit);
      hydrationMl = converted > 0 ? converted : null;
    }

    // Parse optional weight
    double? weightKg;
    final weightRaw = _weightController.text.trim().replaceAll(',', '.');
    if (weightRaw.isNotEmpty) {
      final parsed = double.parse(weightRaw);
      weightKg = double.parse(
        UnitConverter.weightToKg(parsed, prefs.weightUnit).toStringAsFixed(2),
      );
    }

    // Parse optional height
    double? heightCm;
    if (prefs.heightUnit == HeightUnit.cm) {
      final raw = _heightCmController.text.trim().replaceAll(',', '.');
      if (raw.isNotEmpty) {
        heightCm = double.parse(double.parse(raw).toStringAsFixed(1));
      }
    } else {
      final feetRaw = _heightFeetController.text.trim();
      final inchesRaw =
          _heightInchesController.text.trim().replaceAll(',', '.');
      if (feetRaw.isNotEmpty || inchesRaw.isNotEmpty) {
        final feet = int.parse(feetRaw);
        final inches = inchesRaw.isEmpty ? 0.0 : double.parse(inchesRaw);
        heightCm = double.parse(
          UnitConverter.feetInchesToCm(feet, inches).toStringAsFixed(1),
        );
      }
    }

    final now = DateTime.now();
    final dateKey = DaylogDateUtils.toDateKey(_selectedDate);
    final record = DailyRecord(
      id: _existingRecord?.id,
      dateKey: dateKey,
      weightKg: weightKg,
      heightCm: heightCm,
      sleepMinutes: _sleepMinutes,
      sleepQuality: _sleepQuality,
      hydrationMl: hydrationMl,
      mood: _mood,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      activities: List.unmodifiable(_activities),
      foodLogs: List.unmodifiable(_foodLogs),
      completedHabitIds: Set.unmodifiable(_completedHabitIds),
      readingLogs: List.unmodifiable(_readingLogs),
      createdAt: _existingRecord?.createdAt ?? now,
      updatedAt: now,
    );

    if (!record.hasAnyContent) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.l10n.t('journal_need_one_detail')),
          ),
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
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '${context.l10n.t('journal_saved')} · ${DaylogDateUtils.formatShortDate(_selectedDate, locale: context.l10n.languageCode)}',
            ),
          ),
        );
      if (widget.isStandalonePage && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.tf('journal_save_error', {'error': error}),
          ),
        ),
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

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(l10n.t('journal_deleted'))),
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
    _syncUnitPreferenceChanges(prefs);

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
        _applyRecordToForm(latest, ref.read(userPreferencesProvider));
      }
    });

    final habitsAsync = ref.watch(activeHabitsProvider);
    final booksAsync = ref.watch(activeBooksProvider);
    final latestBookPages = ref.watch(latestBookPagesProvider);
    final latestHeightAsync = ref.watch(latestHeightProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final moodTone = SectionColors.mood(brightness);
    final sleepTone = SectionColors.sleep(brightness);
    final waterTone = SectionColors.hydration(brightness);
    final foodTone = SectionColors.food(brightness);
    final activityTone = SectionColors.activity(brightness);
    final readingTone = SectionColors.reading(brightness);
    final habitsTone = SectionColors.habits(brightness);
    final bodyTone = SectionColors.body(brightness);
    final notesTone = SectionColors.notes(brightness);
    final isToday = DaylogDateUtils.isToday(_selectedDate);
    final totalFoodKcal =
        _foodLogs.fold(0, (sum, item) => sum + item.totalCalories);
    final totalActivityMins =
        _activities.fold(0, (sum, item) => sum + item.durationMinutes);
    final totalBurnKcal =
        _activities.fold(0, (sum, item) => sum + item.effectiveCaloriesBurned);
    final hydrationText = _hydrationController.text.trim();
    final hasAnyDraftMetric = _mood != null ||
        _sleepMinutes != null ||
        hydrationText.isNotEmpty ||
        _foodLogs.isNotEmpty ||
        _activities.isNotEmpty ||
        _readingLogs.isNotEmpty ||
        _completedHabitIds.isNotEmpty;
    final draftSectionsCount = [
      _mood != null,
      _sleepMinutes != null || _sleepQuality != null,
      hydrationText.isNotEmpty,
      _foodLogs.isNotEmpty,
      _activities.isNotEmpty,
      _readingLogs.isNotEmpty,
      _completedHabitIds.isNotEmpty,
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
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 116),
                  children: [
                    // Date selector bar with expressive progress
                    ExpressiveSurface(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
                      color: scheme.surfaceContainerHigh,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              IconButton.filledTonal(
                                onPressed: () => _stepDate(-1),
                                tooltip: l10n.t('journal_prev_day'),
                                icon: const Icon(Icons.chevron_left_rounded),
                              ),
                              Expanded(
                                child: InkWell(
                                  onTap: _pickDate,
                                  borderRadius: BorderRadius.circular(14),
                                  child: Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 6),
                                    child: Column(
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.calendar_today_rounded,
                                              size: 15,
                                              color: scheme.primary,
                                            ),
                                            const SizedBox(width: 7),
                                            Text(
                                              DaylogDateUtils
                                                  .formatFriendlyDate(
                                                _selectedDate,
                                                todayLabel:
                                                    l10n.t('common_today'),
                                                yesterdayLabel:
                                                    l10n.t('common_yesterday'),
                                                locale: l10n.languageCode,
                                              ),
                                              style:
                                                  theme.textTheme.titleMedium,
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
                              IconButton.filledTonal(
                                onPressed: isToday ? null : () => _stepDate(1),
                                tooltip: l10n.t('journal_next_day'),
                                icon: const Icon(Icons.chevron_right_rounded),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: ExpressiveWavyProgress(
                              value: (draftSectionsCount / 6).clamp(0.0, 1.0),
                              height: 8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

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
                            if (hydrationText.isNotEmpty) ...[
                              MetricPill(
                                icon: Icons.water_drop_rounded,
                                label:
                                    '$hydrationText ${prefs.hydrationUnit.symbol}',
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
                            if (_readingLogs.isNotEmpty)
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
                            SectionHeader(
                              title: l10n.t('journal_chapter_checkin'),
                              padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
                            ),

                            // Mood section
                            ExpressiveSurface(
                              padding: const EdgeInsets.all(18),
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
                            const SizedBox(height: 14),

                            // Sleep section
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
                            const SizedBox(height: 14),

                            // Hydration section
                            ExpressiveSurface(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      ExpressiveIconBadge(
                                        icon: Icons.water_drop_rounded,
                                        backgroundColor: waterTone.container,
                                        foregroundColor: waterTone.onContainer,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              l10n.t(
                                                  'journal_section_hydration'),
                                              style:
                                                  theme.textTheme.titleMedium,
                                            ),
                                            Text(
                                              hydrationText.isNotEmpty
                                                  ? '$hydrationText ${prefs.hydrationUnit.symbol}'
                                                  : l10n.t('common_optional'),
                                              style: AppTypography.tabular(
                                                theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                  color: hydrationText
                                                          .isNotEmpty
                                                      ? waterTone.accent
                                                      : scheme.onSurfaceVariant,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (_hydrationController.text.isNotEmpty)
                                        TextButton(
                                          onPressed: () => setState(() {
                                            _hasUnsavedChanges = true;
                                            _hydrationController.clear();
                                          }),
                                          child: Text(l10n.t('common_clear')),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    controller: _hydrationController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    decoration: InputDecoration(
                                      labelText:
                                          '${l10n.t('journal_custom_water')} (${l10n.t('common_optional').toLowerCase()})',
                                      suffixText: prefs.hydrationUnit.symbol,
                                      hintText: prefs.hydrationUnit ==
                                              HydrationUnit.ml
                                          ? 'e.g. 2000'
                                          : 'e.g. 64',
                                    ),
                                    validator: (v) =>
                                        DaylogValidators.validateHydrationInput(
                                      v,
                                      prefs.hydrationUnit,
                                    ),
                                    onChanged: (_) => setState(() {}),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: prefs.hydrationUnit ==
                                            HydrationUnit.ml
                                        ? [
                                            ActionChip(
                                              backgroundColor:
                                                  waterTone.container,
                                              side: BorderSide.none,
                                              avatar: Icon(
                                                Icons.add_rounded,
                                                size: 16,
                                                color: waterTone.onContainer,
                                              ),
                                              labelStyle: theme
                                                  .textTheme.labelLarge
                                                  ?.copyWith(
                                                color: waterTone.onContainer,
                                              ),
                                              label: const Text('250 ml'),
                                              onPressed: () =>
                                                  _incrementHydration(
                                                      250, prefs.hydrationUnit),
                                            ),
                                            ActionChip(
                                              backgroundColor:
                                                  waterTone.container,
                                              side: BorderSide.none,
                                              avatar: Icon(
                                                Icons.add_rounded,
                                                size: 16,
                                                color: waterTone.onContainer,
                                              ),
                                              labelStyle: theme
                                                  .textTheme.labelLarge
                                                  ?.copyWith(
                                                color: waterTone.onContainer,
                                              ),
                                              label: const Text('500 ml'),
                                              onPressed: () =>
                                                  _incrementHydration(
                                                      500, prefs.hydrationUnit),
                                            ),
                                            ActionChip(
                                              backgroundColor:
                                                  waterTone.container,
                                              side: BorderSide.none,
                                              avatar: Icon(
                                                Icons.add_rounded,
                                                size: 16,
                                                color: waterTone.onContainer,
                                              ),
                                              labelStyle: theme
                                                  .textTheme.labelLarge
                                                  ?.copyWith(
                                                color: waterTone.onContainer,
                                              ),
                                              label: const Text('750 ml'),
                                              onPressed: () =>
                                                  _incrementHydration(
                                                      750, prefs.hydrationUnit),
                                            ),
                                          ]
                                        : [
                                            ActionChip(
                                              backgroundColor:
                                                  waterTone.container,
                                              side: BorderSide.none,
                                              avatar: Icon(
                                                Icons.add_rounded,
                                                size: 16,
                                                color: waterTone.onContainer,
                                              ),
                                              labelStyle: theme
                                                  .textTheme.labelLarge
                                                  ?.copyWith(
                                                color: waterTone.onContainer,
                                              ),
                                              label: const Text('8 fl oz'),
                                              onPressed: () =>
                                                  _incrementHydration(
                                                UnitConverter.flOzToMl(8),
                                                prefs.hydrationUnit,
                                              ),
                                            ),
                                            ActionChip(
                                              backgroundColor:
                                                  waterTone.container,
                                              side: BorderSide.none,
                                              avatar: Icon(
                                                Icons.add_rounded,
                                                size: 16,
                                                color: waterTone.onContainer,
                                              ),
                                              labelStyle: theme
                                                  .textTheme.labelLarge
                                                  ?.copyWith(
                                                color: waterTone.onContainer,
                                              ),
                                              label: const Text('16 fl oz'),
                                              onPressed: () =>
                                                  _incrementHydration(
                                                UnitConverter.flOzToMl(16),
                                                prefs.hydrationUnit,
                                              ),
                                            ),
                                          ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (showFood || showActivity)
                            SectionHeader(
                              title: l10n.t('journal_chapter_food_move'),
                              subtitle: l10n.t('energy_card_title'),
                            ),
                          if (showFood) ...[
                            // Food & Snacks section
                            ExpressiveSurface(
                              padding: const EdgeInsets.all(18),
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
                                  if (_foodLogs.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    for (var i = 0;
                                        i < _foodLogs.length;
                                        i++) ...[
                                      _FoodLogTile(
                                        item: _foodLogs[i],
                                        onEdit: () => _addOrEditFoodLog(
                                          existing: _foodLogs[i],
                                          index: i,
                                        ),
                                        onRemove: () => setState(() {
                                          _hasUnsavedChanges = true;
                                          _foodLogs.removeAt(i);
                                        }),
                                      ),
                                      if (i < _foodLogs.length - 1)
                                        const SizedBox(height: 8),
                                    ],
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (showActivity) ...[
                            // Physical Activity section
                            ExpressiveSurface(
                              padding: const EdgeInsets.all(18),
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
                                  if (_activities.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    for (var i = 0;
                                        i < _activities.length;
                                        i++) ...[
                                      _ActivityTile(
                                        item: _activities[i],
                                        onEdit: () => _addOrEditActivity(
                                          existing: _activities[i],
                                          index: i,
                                        ),
                                        onRemove: () => setState(() {
                                          _hasUnsavedChanges = true;
                                          _activities.removeAt(i);
                                        }),
                                      ),
                                      if (i < _activities.length - 1)
                                        const SizedBox(height: 8),
                                    ],
                                  ],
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
                            SectionHeader(
                              title: l10n.t('reading_title'),
                              padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
                            ),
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
                          if (showMore) ...[
                            SectionHeader(
                              title: l10n.t('journal_chapter_habits_notes'),
                            ),

                            // Daily Habits section
                            ExpressiveSurface(
                              padding: const EdgeInsets.all(18),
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
                            const SizedBox(height: 14),

                            // Body Measurements (Optional, neutral, collapsible)
                            ExpressiveSurface(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  InkWell(
                                    onTap: () => setState(
                                      () => _showMeasurements =
                                          !_showMeasurements,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 2),
                                      child: Row(
                                        children: [
                                          ExpressiveIconBadge(
                                            icon: Icons.straighten_rounded,
                                            backgroundColor: bodyTone.container,
                                            foregroundColor:
                                                bodyTone.onContainer,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  l10n.t(
                                                      'journal_section_body'),
                                                  style: theme
                                                      .textTheme.titleMedium,
                                                ),
                                                Text(
                                                  l10n.t(
                                                      'journal_body_optional'),
                                                  style:
                                                      theme.textTheme.bodySmall,
                                                ),
                                              ],
                                            ),
                                          ),
                                          Icon(
                                            _showMeasurements
                                                ? Icons.expand_less_rounded
                                                : Icons.expand_more_rounded,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  AnimatedCrossFade(
                                    duration: const Duration(milliseconds: 220),
                                    crossFadeState: _showMeasurements
                                        ? CrossFadeState.showSecond
                                        : CrossFadeState.showFirst,
                                    firstChild: const SizedBox.shrink(),
                                    secondChild: Padding(
                                      padding: const EdgeInsets.only(top: 16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          TextFormField(
                                            controller: _weightController,
                                            keyboardType: const TextInputType
                                                .numberWithOptions(
                                              decimal: true,
                                            ),
                                            decoration: InputDecoration(
                                              labelText:
                                                  '${l10n.t('unit_weight')} (${prefs.weightUnit.symbol})',
                                              suffixText:
                                                  prefs.weightUnit.symbol,
                                            ),
                                            validator: (v) => DaylogValidators
                                                .validateWeightInput(
                                              v,
                                              prefs.weightUnit,
                                            ),
                                          ),
                                          const SizedBox(height: 14),
                                          if (prefs.heightUnit == HeightUnit.cm)
                                            TextFormField(
                                              controller: _heightCmController,
                                              keyboardType: const TextInputType
                                                  .numberWithOptions(
                                                decimal: true,
                                              ),
                                              decoration: InputDecoration(
                                                labelText:
                                                    '${l10n.t('unit_height')} (cm)',
                                                suffixText: 'cm',
                                                helperText: _latestHeightHelper(
                                                  latestHeightAsync.valueOrNull,
                                                  prefs.heightUnit,
                                                ),
                                              ),
                                              validator: DaylogValidators
                                                  .validateHeightCmInput,
                                            )
                                          else ...[
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: TextFormField(
                                                    controller:
                                                        _heightFeetController,
                                                    keyboardType:
                                                        TextInputType.number,
                                                    inputFormatters: [
                                                      FilteringTextInputFormatter
                                                          .digitsOnly,
                                                    ],
                                                    decoration:
                                                        const InputDecoration(
                                                      labelText: 'Height (ft)',
                                                      suffixText: 'ft',
                                                    ),
                                                    validator: (v) =>
                                                        DaylogValidators
                                                            .validateHeightFeetInchesInput(
                                                      v,
                                                      _heightInchesController
                                                          .text,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: TextFormField(
                                                    controller:
                                                        _heightInchesController,
                                                    keyboardType:
                                                        const TextInputType
                                                            .numberWithOptions(
                                                            decimal: true),
                                                    decoration:
                                                        const InputDecoration(
                                                      labelText: 'Inches',
                                                      suffixText: 'in',
                                                    ),
                                                    validator: (v) =>
                                                        DaylogValidators
                                                            .validateHeightFeetInchesInput(
                                                      _heightFeetController
                                                          .text,
                                                      v,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            if (_latestHeightHelper(
                                                  latestHeightAsync.valueOrNull,
                                                  prefs.heightUnit,
                                                ) !=
                                                null)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 6,
                                                  left: 12,
                                                ),
                                                child: Text(
                                                  _latestHeightHelper(
                                                    latestHeightAsync
                                                        .valueOrNull,
                                                    prefs.heightUnit,
                                                  )!,
                                                  style:
                                                      theme.textTheme.bodySmall,
                                                ),
                                              ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Personal notes
                            ExpressiveSurface(
                              padding: const EdgeInsets.all(18),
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
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    border: Border(
                      top: BorderSide(
                        color: scheme.outlineVariant.withValues(alpha: 0.4),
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

  String? _latestHeightHelper(
    ({double heightCm, String dateKey})? latest,
    HeightUnit unit,
  ) {
    if (latest == null) return null;
    final formatted = UnitConverter.formatHeight(latest.heightCm, unit);
    final date = DaylogDateUtils.formatShortDate(
      DaylogDateUtils.parseDateKey(latest.dateKey),
      locale: context.l10n.languageCode,
    );
    return context.l10n.tf('journal_last_recorded', {
      'value': formatted,
      'date': date,
    });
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

    return ExpressiveTapScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.2)
              : scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(18),
          border: selected ? Border.all(color: accent, width: 1.8) : null,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                level.icon,
                size: 25,
                color: selected ? accent : scheme.onSurfaceVariant,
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
      color: scheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
      color: scheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
