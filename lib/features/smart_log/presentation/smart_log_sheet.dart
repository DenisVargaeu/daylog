import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/section_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/models/book_item.dart';
import '../../../shared/models/caffeine_and_tags.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/food_item.dart';
import '../../../shared/models/medication_item.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../journal/data/journal_repository.dart';
import '../../modules/data/module_repository.dart';
import '../../settings/data/preferences_repository.dart';
import '../domain/smart_log_parser.dart';

/// Material 3 Expressive modal bottom sheet that turns a free-form natural
/// language sentence into structured, verifiable Daylog entries — 100% offline.
class SmartLogSheet extends ConsumerStatefulWidget {
  const SmartLogSheet({super.key, this.dateKey});

  final String? dateKey;

  static Future<bool> show(BuildContext context, {String? dateKey}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => SmartLogSheet(dateKey: dateKey),
    );
    return saved == true;
  }

  @override
  ConsumerState<SmartLogSheet> createState() => _SmartLogSheetState();
}

class _SmartLogSheetState extends ConsumerState<SmartLogSheet> {
  final _textController = TextEditingController();
  final Set<String> _excludedKeys = <String>{};
  bool _attachAsNote = false;
  bool _saving = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _toggleIncluded(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      if (!_excludedKeys.remove(key)) {
        _excludedKeys.add(key);
      }
    });
  }

  bool _isIncluded(String key) => !_excludedKeys.contains(key);

  Future<void> _apply(SmartLogParseResult parsed) async {
    if (_saving) return;
    setState(() => _saving = true);

    final targetDateKey =
        widget.dateKey ?? DaylogDateUtils.toDateKey(DaylogDateUtils.today());
    final repo = ref.read(journalRepositoryProvider);
    final now = DateTime.now();

    try {
      final existing = await repo.getRecordByDateKey(targetDateKey);

      // Hydration adds to existing today total (clamped cleanly to max).
      int? nextHydration = existing?.hydrationMl;
      if (parsed.hydrationDeltaMl != null && _isIncluded('hydration')) {
        nextHydration =
            ((existing?.hydrationMl ?? 0) + parsed.hydrationDeltaMl!)
                .clamp(0, DaylogValidators.maxHydrationMl);
      }

      // Sleep
      int? nextSleepMinutes = existing?.sleepMinutes;
      var nextSleepQuality = existing?.sleepQuality;
      if ((parsed.sleepMinutes != null || parsed.sleepQuality != null) &&
          _isIncluded('sleep')) {
        if (parsed.sleepMinutes != null) nextSleepMinutes = parsed.sleepMinutes;
        if (parsed.sleepQuality != null) nextSleepQuality = parsed.sleepQuality;
      }

      // Mood
      var nextMood = existing?.mood;
      if (parsed.mood != null && _isIncluded('mood')) {
        nextMood = parsed.mood;
      }

      // Body & steps
      var nextWeight = existing?.weightKg;
      if (parsed.weightKg != null && _isIncluded('weight')) {
        nextWeight = parsed.weightKg;
      }
      var nextHeight = existing?.heightCm;
      if (parsed.heightCm != null && _isIncluded('height')) {
        nextHeight = parsed.heightCm;
      }
      var nextSteps = existing?.steps;
      if (parsed.steps != null && _isIncluded('steps')) {
        nextSteps = parsed.steps;
      }
      var nextPulseBpm = existing?.pulseBpm;
      if (parsed.pulseBpm != null && _isIncluded('pulse')) {
        nextPulseBpm = parsed.pulseBpm;
      }
      var nextScreenTime = existing?.screenTimeMinutes;
      if (parsed.screenTimeMinutes != null && _isIncluded('screen_time')) {
        nextScreenTime = parsed.screenTimeMinutes;
      }

      // Habits (merge selected habit IDs)
      final nextHabitIds = <int>{
        ...(existing?.completedHabitIds ?? const <int>{}),
        for (var i = 0; i < parsed.completedHabits.length; i++)
          if (_isIncluded('habit_$i')) parsed.completedHabits[i].id,
      };

      // Medication logs (upsert by slotKey)
      final medLogsBySlot = <String, MedicationLogItem>{
        for (final ml
            in existing?.medicationLogs ?? const <MedicationLogItem>[])
          ml.slotKey: ml,
      };
      for (var i = 0; i < parsed.medicationLogs.length; i++) {
        if (_isIncluded('med_$i')) {
          final ml = parsed.medicationLogs[i];
          medLogsBySlot[ml.slotKey] = ml;
        }
      }

      // Caffeine logs (append selected items)
      final nextCaffeine = [
        ...(existing?.caffeineLogs ?? const <CaffeineLogItem>[]),
        for (var i = 0; i < parsed.caffeineLogs.length; i++)
          if (_isIncluded('caff_$i')) parsed.caffeineLogs[i],
      ]..sort((a, b) => a.timeMinutes.compareTo(b.timeMinutes));

      // Activities (append selected items)
      final nextActivities = [
        ...(existing?.activities ?? const <ActivityItem>[]),
        for (var i = 0; i < parsed.activities.length; i++)
          if (_isIncluded('act_$i')) parsed.activities[i],
      ];

      // Food logs (append selected items)
      final nextFoods = [
        ...(existing?.foodLogs ?? const <FoodLogItem>[]),
        for (var i = 0; i < parsed.foodLogs.length; i++)
          if (_isIncluded('food_$i')) parsed.foodLogs[i],
      ];

      // Day tags (merge selected tags)
      final nextTags = DayTagCodec.normalizeList([
        ...(existing?.dayTags ?? const <String>[]),
        for (var i = 0; i < parsed.dayTags.length; i++)
          if (_isIncluded('tag_$i')) parsed.dayTags[i],
      ]);

      // Reading logs (upsert by bookId)
      final readingByBook = <int, BookReadingLogItem>{
        for (final rl in existing?.readingLogs ?? const <BookReadingLogItem>[])
          rl.bookId: rl,
      };
      for (var i = 0; i < parsed.readingLogs.length; i++) {
        if (_isIncluded('read_$i')) {
          final rl = parsed.readingLogs[i];
          readingByBook[rl.bookId] = rl;
        }
      }

      // Optional raw note attachment
      var nextNotes = existing?.notes;
      final rawText = _textController.text.trim();
      if (_attachAsNote && rawText.isNotEmpty) {
        if (nextNotes == null || nextNotes.trim().isEmpty) {
          nextNotes = rawText;
        } else {
          nextNotes = '${nextNotes.trim()}\n$rawText';
        }
        if (nextNotes.length > DaylogValidators.maxNotesLength) {
          nextNotes = nextNotes.substring(0, DaylogValidators.maxNotesLength);
        }
      }

      final record = DailyRecord(
        id: existing?.id,
        dateKey: targetDateKey,
        weightKg: nextWeight,
        heightCm: nextHeight,
        sleepMinutes: nextSleepMinutes,
        sleepQuality: nextSleepQuality,
        hydrationMl: nextHydration,
        steps: nextSteps,
        screenTimeMinutes: nextScreenTime,
        pulseBpm: nextPulseBpm,
        mood: nextMood,
        notes: nextNotes,
        activities: List.unmodifiable(nextActivities),
        foodLogs: List.unmodifiable(nextFoods),
        completedHabitIds: Set.unmodifiable(nextHabitIds),
        readingLogs: List.unmodifiable(readingByBook.values.toList()),
        medicationLogs: List.unmodifiable(medLogsBySlot.values.toList()),
        caffeineLogs: List.unmodifiable(nextCaffeine),
        dayTags: nextTags,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );

      if (!record.hasAnyContent) {
        setState(() => _saving = false);
        return;
      }

      final todayKey = DaylogDateUtils.toDateKey(DaylogDateUtils.today());
      if (targetDateKey == todayKey &&
          ref.read(currentDateKeyProvider) != todayKey) {
        ref.read(currentDateKeyProvider.notifier).state = todayKey;
      }

      await repo.saveRecord(record);
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final prefs = ref.watch(userPreferencesProvider);
    final foodCatalog = ref.watch(effectiveFoodCatalogProvider);
    final moduleBundle = ref.watch(activeModuleBundleProvider);
    final activeBooks =
        ref.watch(activeBooksProvider).valueOrNull ?? const <BookItem>[];
    final activeHabits = ref.watch(activeHabitsProvider).valueOrNull ??
        const <HabitDefinition>[];
    final activeMeds = ref.watch(activeMedicationsProvider).valueOrNull ??
        const <MedicationItem>[];
    final todayRecord = ref.watch(todayRecordProvider).valueOrNull;
    final takenMedSlots = {
      for (final ml
          in todayRecord?.medicationLogs ?? const <MedicationLogItem>[])
        ml.slotKey,
    };
    final latestWeight = ref.watch(latestWeightProvider);
    final effectiveWeight =
        prefs.useWeightForEstimates ? latestWeight?.weightKg : null;

    final parsed = SmartLogParser.parse(
      _textController.text,
      foodCatalog: foodCatalog,
      activeBooks: activeBooks,
      activeHabits: activeHabits,
      activeMedications: activeMeds,
      alreadyTakenMedSlots: takenMedSlots,
      moduleBundle: moduleBundle,
      languageCode: l10n.languageCode,
      userWeightKg: effectiveWeight,
    );

    final previewItems = <_PreviewChipData>[
      if (parsed.hydrationDeltaMl != null)
        _PreviewChipData(
          key: 'hydration',
          icon: Icons.water_drop_rounded,
          label:
              '+${UnitConverter.formatHydration(parsed.hydrationDeltaMl!, prefs.hydrationUnit)}',
          tone: SectionColors.hydration(brightness),
        ),
      if (parsed.sleepMinutes != null || parsed.sleepQuality != null)
        _PreviewChipData(
          key: 'sleep',
          icon: Icons.bedtime_rounded,
          label: [
            if (parsed.sleepMinutes != null)
              UnitConverter.formatSleepDuration(parsed.sleepMinutes!),
            if (parsed.sleepQuality != null)
              l10n.sleepQualityLabel(parsed.sleepQuality!),
          ].join(' · '),
          tone: SectionColors.sleep(brightness),
        ),
      if (parsed.mood != null)
        _PreviewChipData(
          key: 'mood',
          icon: parsed.mood!.icon,
          label:
              '${l10n.t('home_bento_mood')}: ${l10n.moodLabel(parsed.mood!)}',
          tone: SectionColors.mood(brightness),
        ),
      for (var i = 0; i < parsed.caffeineLogs.length; i++)
        _PreviewChipData(
          key: 'caff_$i',
          icon: parsed.caffeineLogs[i].drinkType.icon,
          label:
              '${parsed.caffeineLogs[i].drinkType == CaffeineDrinkType.custom && (parsed.caffeineLogs[i].note?.isNotEmpty ?? false) ? parsed.caffeineLogs[i].note! : l10n.caffeineDrinkLabel(parsed.caffeineLogs[i].drinkType)} · ${parsed.caffeineLogs[i].caffeineMg} mg (${parsed.caffeineLogs[i].timeOfDay})',
          tone: SectionColors.food(brightness),
        ),
      for (var i = 0; i < parsed.activities.length; i++)
        _PreviewChipData(
          key: 'act_$i',
          icon: parsed.activities[i].type.icon,
          label:
              '${parsed.activities[i].note != null && parsed.activities[i].note!.isNotEmpty ? parsed.activities[i].note! : l10n.activityTypeLabel(parsed.activities[i].type)} · ${UnitConverter.formatActivityDuration(parsed.activities[i].durationMinutes)}',
          tone: SectionColors.activity(brightness),
        ),
      for (var i = 0; i < parsed.foodLogs.length; i++)
        _PreviewChipData(
          key: 'food_$i',
          icon: Icons.restaurant_rounded,
          label:
              '${parsed.foodLogs[i].foodName} (${parsed.foodLogs[i].formattedServings}) · ~${parsed.foodLogs[i].totalCalories} kcal',
          tone: SectionColors.food(brightness),
        ),
      for (var i = 0; i < parsed.dayTags.length; i++)
        _PreviewChipData(
          key: 'tag_$i',
          icon: BuiltInDayTag.iconForKey(parsed.dayTags[i]),
          label: l10n.dayTagLabel(parsed.dayTags[i]),
          tone: SectionColors.mood(brightness),
        ),
      if (parsed.weightKg != null)
        _PreviewChipData(
          key: 'weight',
          icon: Icons.monitor_weight_outlined,
          label: UnitConverter.formatWeight(parsed.weightKg!, prefs.weightUnit),
          tone: SectionColors.body(brightness),
        ),
      if (parsed.heightCm != null)
        _PreviewChipData(
          key: 'height',
          icon: Icons.straighten_rounded,
          label: UnitConverter.formatHeight(parsed.heightCm!, prefs.heightUnit),
          tone: SectionColors.body(brightness),
        ),
      if (parsed.steps != null)
        _PreviewChipData(
          key: 'steps',
          icon: Icons.directions_walk_rounded,
          label:
              '${UnitConverter.formatStepsCount(parsed.steps!)} ${l10n.t('steps_unit')}',
          tone: SectionColors.activity(brightness),
        ),
      if (parsed.pulseBpm != null)
        _PreviewChipData(
          key: 'pulse',
          icon: Icons.favorite_rounded,
          label: '${parsed.pulseBpm} BPM',
          tone: SectionColors.notes(brightness),
        ),
      if (parsed.screenTimeMinutes != null)
        _PreviewChipData(
          key: 'screen_time',
          icon: Icons.phone_android_rounded,
          label:
              '${l10n.t('st_title')}: ${UnitConverter.formatSleepDuration(parsed.screenTimeMinutes!)}',
          tone: SectionColors.sleep(brightness),
        ),
      for (var i = 0; i < parsed.completedHabits.length; i++)
        _PreviewChipData(
          key: 'habit_$i',
          icon: parsed.completedHabits[i].icon,
          label: parsed.completedHabits[i].name,
          tone: SectionColors.habits(brightness),
        ),
      for (var i = 0; i < parsed.medicationLogs.length; i++)
        _PreviewChipData(
          key: 'med_$i',
          icon: Icons.medication_rounded,
          label:
              '${parsed.medicationLogs[i].medicationName} (${parsed.medicationLogs[i].scheduledTime})',
          tone: SectionColors.medications(brightness),
        ),
      for (var i = 0; i < parsed.readingLogs.length; i++)
        _PreviewChipData(
          key: 'read_$i',
          icon: Icons.menu_book_rounded,
          label:
              '${parsed.readingLogs[i].bookTitle} · p. ${parsed.readingLogs[i].pageNumber}',
          tone: SectionColors.reading(brightness),
        ),
    ];

    final selectedCount =
        previewItems.where((item) => _isIncluded(item.key)).length;
    final canApply = selectedCount > 0 ||
        (_attachAsNote && _textController.text.trim().isNotEmpty);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                ExpressiveIconBadge(
                  icon: Icons.auto_awesome_rounded,
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              l10n.t('smart_log_title'),
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              l10n.t('smart_log_offline_badge'),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSecondaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        l10n.t('smart_log_subtitle'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.t('common_close'),
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Natural language text input
            TextField(
              controller: _textController,
              autofocus: true,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: l10n.t('smart_log_hint'),
                suffixIcon: _textController.text.isNotEmpty
                    ? IconButton(
                        tooltip: l10n.t('common_clear'),
                        onPressed: () => setState(() {
                          _textController.clear();
                          _excludedKeys.clear();
                        }),
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),

            // 1-tap example sentences when input is empty
            if (_textController.text.trim().isEmpty) ...[
              Text(
                l10n.t('smart_log_examples_label'),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final key in const [
                    'smart_log_example_1',
                    'smart_log_example_2',
                    'smart_log_example_3',
                  ])
                    ActionChip(
                      label: Text(
                        l10n.t(key),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      backgroundColor: scheme.surfaceContainerLow,
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _textController.text = l10n.t(key);
                          _excludedKeys.clear();
                        });
                      },
                    ),
                ],
              ),
            ] else if (previewItems.isEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  l10n.t('smart_log_nothing_detected'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ] else ...[
              Row(
                children: [
                  Text(
                    l10n.tf('smart_log_detected_header', {
                      'count': selectedCount,
                    }),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    l10n.t('smart_log_tap_toggle_hint'),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final item in previewItems)
                    Builder(
                      builder: (context) {
                        final included = _isIncluded(item.key);
                        return FilterChip(
                          selected: included,
                          showCheckmark: false,
                          avatar: Icon(
                            included ? item.icon : Icons.remove_circle_outline,
                            size: 16,
                            color: included
                                ? item.tone.onContainer
                                : scheme.onSurfaceVariant,
                          ),
                          label: Text(
                            item.label,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: included
                                  ? item.tone.onContainer
                                  : scheme.onSurfaceVariant,
                              fontWeight:
                                  included ? FontWeight.w700 : FontWeight.w500,
                              decoration:
                                  included ? null : TextDecoration.lineThrough,
                            ),
                          ),
                          selectedColor: item.tone.container,
                          backgroundColor: scheme.surfaceContainerLow,
                          onSelected: (_) => _toggleIncluded(item.key),
                        );
                      },
                    ),
                ],
              ),
            ],

            if (_textController.text.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  l10n.t('smart_log_attach_note'),
                  style: theme.textTheme.bodyMedium,
                ),
                value: _attachAsNote,
                onChanged: (v) => setState(() => _attachAsNote = v),
              ),
            ],

            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(false),
                    child: Text(l10n.t('common_cancel')),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed:
                        (!canApply || _saving) ? null : () => _apply(parsed),
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      selectedCount > 0
                          ? l10n.tf('smart_log_apply_count', {
                              'count': selectedCount,
                            })
                          : l10n.t('smart_log_apply_btn'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewChipData {
  const _PreviewChipData({
    required this.key,
    required this.icon,
    required this.label,
    required this.tone,
  });

  final String key;
  final IconData icon;
  final String label;
  final CategoryTone tone;
}
