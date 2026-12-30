import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_shapes.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/section_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/models/caffeine_and_tags.dart';
import '../../../../shared/widgets/expressive_section.dart';
import '../../../modules/domain/daylog_module.dart';

/// Quick 1-tap & custom caffeine beverage tracker for a journal day.
///
/// Tracks approximate mg and local time (`HH:mm`) so Analytics can neutrally
/// compare afternoon/evening caffeine timing against sleep quality and duration.
class CaffeineSectionEditor extends StatelessWidget {
  const CaffeineSectionEditor({
    super.key,
    required this.logs,
    required this.onChanged,
    this.moduleDrinks = const [],
  });

  final List<CaffeineLogItem> logs;
  final ValueChanged<List<CaffeineLogItem>> onChanged;
  final List<DaylogModuleCaffeineDrink> moduleDrinks;

  static const List<CaffeineDrinkType> _quickDrinks = [
    CaffeineDrinkType.espresso,
    CaffeineDrinkType.coffee,
    CaffeineDrinkType.latte,
    CaffeineDrinkType.tea,
    CaffeineDrinkType.matcha,
    CaffeineDrinkType.energyDrink,
    CaffeineDrinkType.cola,
  ];

  void _quickAdd(CaffeineDrinkType type) {
    HapticFeedback.lightImpact();
    final nowTime = CaffeineLogItem.formatTimeOfDay(DateTime.now());
    final next = [
      ...logs,
      CaffeineLogItem(
        drinkType: type,
        caffeineMg: type.defaultMg,
        timeOfDay: nowTime,
      ),
    ]..sort((a, b) => a.timeMinutes.compareTo(b.timeMinutes));
    onChanged(next);
  }

  void _quickAddModuleDrink(
    DaylogModuleCaffeineDrink drink,
    String langCode,
  ) {
    HapticFeedback.lightImpact();
    final nowTime = CaffeineLogItem.formatTimeOfDay(DateTime.now());
    final next = [
      ...logs,
      CaffeineLogItem(
        drinkType: CaffeineDrinkType.custom,
        caffeineMg: drink.caffeineMg,
        timeOfDay: nowTime,
        note: drink.localizedName(langCode),
      ),
    ]..sort((a, b) => a.timeMinutes.compareTo(b.timeMinutes));
    onChanged(next);
  }

  Future<void> _openEditor(
    BuildContext context, {
    CaffeineLogItem? existing,
    int? index,
  }) async {
    final result = await showModalBottomSheet<CaffeineLogItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _CaffeineItemEditorSheet(initial: existing),
    );
    if (result == null) return;
    final next = List<CaffeineLogItem>.from(logs);
    if (index != null && index >= 0 && index < next.length) {
      next[index] = result;
    } else {
      next.add(result);
    }
    next.sort((a, b) => a.timeMinutes.compareTo(b.timeMinutes));
    onChanged(next);
  }

  void _removeAt(int index) {
    HapticFeedback.selectionClick();
    final next = List<CaffeineLogItem>.from(logs)..removeAt(index);
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final tone = SectionColors.food(theme.brightness);
    final totalMg = logs.fold(0, (s, e) => s + e.caffeineMg);
    final latest = logs.isEmpty ? null : logs.last;
    final hasLate = logs.any((e) => e.isAfternoonOrEvening);

    return ExpressiveSurface(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressiveIconBadge(
                icon: Icons.coffee_rounded,
                backgroundColor: tone.container,
                foregroundColor: tone.onContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.t('caff_section_title'),
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      logs.isEmpty
                          ? l10n.t('caff_section_empty')
                          : l10n.tf('caff_summary_sub', {
                              'mg': totalMg,
                              'count': logs.length,
                              'time': latest!.timeOfDay,
                            }),
                      style: AppTypography.tabular(
                        theme.textTheme.bodySmall?.copyWith(
                          color: logs.isNotEmpty
                              ? tone.accent
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: tone.container,
                  foregroundColor: tone.onContainer,
                ),
                onPressed: () => _openEditor(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(l10n.t('caff_custom_btn')),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 1-tap quick beverage chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final drink in _quickDrinks)
                ActionChip(
                  avatar: Icon(
                    drink.icon,
                    size: 16,
                    color: tone.accent,
                  ),
                  label: Text(
                    '${l10n.caffeineDrinkLabel(drink)} · ${drink.defaultMg} mg',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  backgroundColor: scheme.surfaceContainerLow,
                  side: BorderSide(
                    color: scheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                  onPressed: () => _quickAdd(drink),
                ),
              for (final modDrink in moduleDrinks)
                ActionChip(
                  avatar: Icon(
                    modDrink.icon,
                    size: 16,
                    color: tone.accent,
                  ),
                  label: Text(
                    '${modDrink.localizedName(l10n.languageCode)} · ${modDrink.caffeineMg} mg',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  backgroundColor: scheme.surfaceContainerLow,
                  side: BorderSide(
                    color: tone.accent.withValues(alpha: 0.35),
                  ),
                  onPressed: () =>
                      _quickAddModuleDrink(modDrink, l10n.languageCode),
                ),
            ],
          ),

          if (logs.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (var i = 0; i < logs.length; i++) ...[
              _CaffeineLogRow(
                item: logs[i],
                tone: tone,
                onEdit: () => _openEditor(context, existing: logs[i], index: i),
                onRemove: () => _removeAt(i),
              ),
              if (i < logs.length - 1) const SizedBox(height: 8),
            ],
            if (hasLate) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 15,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.t('caff_late_note'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
          const SizedBox(height: 8),
          Text(
            l10n.t('caff_estimate_note'),
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _CaffeineLogRow extends StatelessWidget {
  const _CaffeineLogRow({
    required this.item,
    required this.tone,
    required this.onEdit,
    required this.onRemove,
  });

  final CaffeineLogItem item;
  final CategoryTone tone;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;

    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
          child: Row(
            children: [
              ExpressiveIconBadge(
                icon: item.drinkType.icon,
                size: 32,
                iconSize: 17,
                backgroundColor: tone.container,
                foregroundColor: tone.onContainer,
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
                            l10n.caffeineDrinkLabel(item.drinkType),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tone.container.withValues(alpha: 0.75),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            item.timeOfDay,
                            style: AppTypography.tabular(
                              theme.textTheme.labelSmall?.copyWith(
                                color: tone.onContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      item.note != null && item.note!.isNotEmpty
                          ? '~${item.caffeineMg} mg · ${item.note}'
                          : '~${item.caffeineMg} mg',
                      style: AppTypography.tabular(
                        theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.t('common_delete'),
                onPressed: onRemove,
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CaffeineItemEditorSheet extends StatefulWidget {
  const _CaffeineItemEditorSheet({this.initial});

  final CaffeineLogItem? initial;

  @override
  State<_CaffeineItemEditorSheet> createState() =>
      _CaffeineItemEditorSheetState();
}

class _CaffeineItemEditorSheetState extends State<_CaffeineItemEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late CaffeineDrinkType _drinkType;
  late TimeOfDay _time;
  late TextEditingController _mgController;
  late TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _drinkType = widget.initial?.drinkType ?? CaffeineDrinkType.coffee;
    _time = widget.initial != null
        ? CaffeineLogItem.parseFlutterTime(widget.initial!.timeOfDay)
        : TimeOfDay.now();
    _mgController = TextEditingController(
      text: (widget.initial?.caffeineMg ?? _drinkType.defaultMg).toString(),
    );
    _noteController = TextEditingController(text: widget.initial?.note ?? '');
  }

  @override
  void dispose() {
    _mgController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
    );
    if (picked != null) {
      setState(() => _time = picked);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final mg = int.parse(_mgController.text.trim());
    final note = _noteController.text.trim();
    Navigator.of(context).pop(
      CaffeineLogItem(
        id: widget.initial?.id,
        drinkType: _drinkType,
        caffeineMg: mg,
        timeOfDay: CaffeineLogItem.formatFlutterTime(_time),
        note: note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final tone = SectionColors.food(theme.brightness);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.initial == null
                    ? l10n.t('caff_editor_add_title')
                    : l10n.t('caff_editor_edit_title'),
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final type in CaffeineDrinkType.values)
                    ChoiceChip(
                      selected: _drinkType == type,
                      showCheckmark: false,
                      selectedColor: tone.container,
                      avatar: Icon(
                        type.icon,
                        size: 17,
                        color: _drinkType == type
                            ? tone.onContainer
                            : scheme.onSurfaceVariant,
                      ),
                      label: Text(l10n.caffeineDrinkLabel(type)),
                      onSelected: (_) {
                        setState(() {
                          _drinkType = type;
                          if (type != CaffeineDrinkType.custom) {
                            _mgController.text = type.defaultMg.toString();
                          }
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _mgController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: l10n.t('caff_mg_label'),
                        suffixText: 'mg',
                      ),
                      validator: DaylogValidators.validateCaffeineMgInput,
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.schedule_rounded, size: 18),
                    label: Text(
                      CaffeineLogItem.formatFlutterTime(_time),
                      style: AppTypography.tabular(theme.textTheme.titleSmall),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _noteController,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 80,
                decoration: InputDecoration(
                  labelText: l10n.t('caff_note_label'),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.t('common_cancel')),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: _submit,
                      child: Text(
                        widget.initial == null
                            ? l10n.t('common_add')
                            : l10n.t('common_save'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Neutral day tags & feelings/symptoms chip picker for a journal day.
class DayTagsSectionEditor extends StatelessWidget {
  const DayTagsSectionEditor({
    super.key,
    required this.selectedTags,
    required this.onChanged,
    this.moduleTags = const [],
  });

  final List<String> selectedTags;
  final ValueChanged<List<String>> onChanged;
  final List<DaylogModuleDayTag> moduleTags;

  bool _isSelected(String tagKey) {
    final lower = tagKey.toLowerCase();
    return selectedTags.any((t) => t.toLowerCase() == lower);
  }

  void _toggleTag(String tagKey) {
    HapticFeedback.selectionClick();
    final lower = tagKey.toLowerCase();
    final next = List<String>.from(selectedTags);
    final idx = next.indexWhere((t) => t.toLowerCase() == lower);
    if (idx >= 0) {
      next.removeAt(idx);
    } else {
      next.add(tagKey);
    }
    onChanged(DayTagCodec.normalizeList(next));
  }

  Future<void> _addCustomTag(BuildContext context) async {
    final added = await showDialog<String>(
      context: context,
      builder: (_) => const _CustomDayTagDialog(),
    );
    if (added == null) return;
    if (!_isSelected(added)) {
      onChanged(DayTagCodec.normalizeList([...selectedTags, added]));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final moodTone = SectionColors.mood(theme.brightness);
    final moduleTagNamesLower = {
      for (final mt in moduleTags)
        for (final v in mt.name.allVariants) v.toLowerCase(),
    };
    final customTags = selectedTags
        .where(
          (t) =>
              BuiltInDayTag.tryFromKey(t) == null &&
              !moduleTagNamesLower.contains(t.toLowerCase()),
        )
        .toList();

    return ExpressiveSurface(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressiveIconBadge(
                icon: Icons.sell_outlined,
                backgroundColor: moodTone.container,
                foregroundColor: moodTone.onContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.t('tags_section_title'),
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      selectedTags.isEmpty
                          ? l10n.t('tags_section_empty')
                          : l10n.tf('tags_selected_count', {
                              'count': selectedTags.length,
                            }),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: selectedTags.isNotEmpty
                            ? moodTone.accent
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => _addCustomTag(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(l10n.t('tags_custom_btn')),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tag in BuiltInDayTag.values)
                Builder(
                  builder: (context) {
                    final selected = _isSelected(tag.key);
                    final tone = _tagTone(tag.category, theme.brightness);
                    return FilterChip(
                      selected: selected,
                      showCheckmark: false,
                      avatar: Icon(
                        selected ? Icons.check_rounded : tag.icon,
                        size: 16,
                        color: selected
                            ? tone.onContainer
                            : scheme.onSurfaceVariant,
                      ),
                      label: Text(
                        l10n.dayTagLabel(tag.key),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: selected ? tone.onContainer : scheme.onSurface,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      selectedColor: tone.container,
                      backgroundColor: scheme.surfaceContainerLow,
                      side: BorderSide(
                        color: selected
                            ? tone.accent.withValues(alpha: 0.5)
                            : scheme.outlineVariant.withValues(alpha: 0.4),
                      ),
                      onSelected: (_) => _toggleTag(tag.key),
                    );
                  },
                ),
              for (final modTag in moduleTags)
                Builder(
                  builder: (context) {
                    final displayName = modTag.localizedName(l10n.languageCode);
                    final selected = _isSelected(displayName);
                    final tone = _tagTone(modTag.category, theme.brightness);
                    return FilterChip(
                      selected: selected,
                      showCheckmark: false,
                      avatar: Icon(
                        selected ? Icons.check_rounded : modTag.icon,
                        size: 16,
                        color: selected
                            ? tone.onContainer
                            : scheme.onSurfaceVariant,
                      ),
                      label: Text(
                        displayName,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: selected ? tone.onContainer : scheme.onSurface,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      selectedColor: tone.container,
                      backgroundColor: scheme.surfaceContainerLow,
                      side: BorderSide(
                        color: selected
                            ? tone.accent.withValues(alpha: 0.5)
                            : tone.accent.withValues(alpha: 0.25),
                      ),
                      onSelected: (_) => _toggleTag(displayName),
                    );
                  },
                ),
              for (final custom in customTags)
                InputChip(
                  selected: true,
                  showCheckmark: false,
                  avatar: Icon(
                    Icons.label_rounded,
                    size: 16,
                    color: moodTone.onContainer,
                  ),
                  label: Text(
                    custom,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: moodTone.onContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  selectedColor: moodTone.container,
                  onDeleted: () => _toggleTag(custom),
                  onPressed: () => _toggleTag(custom),
                ),
            ],
          ),
        ],
      ),
    );
  }

  static CategoryTone _tagTone(DayTagCategory cat, Brightness brightness) =>
      switch (cat) {
        DayTagCategory.body => SectionColors.notes(brightness),
        DayTagCategory.mind => SectionColors.mood(brightness),
        DayTagCategory.context => SectionColors.habits(brightness),
      };
}

class _CustomDayTagDialog extends StatefulWidget {
  const _CustomDayTagDialog();

  @override
  State<_CustomDayTagDialog> createState() => _CustomDayTagDialogState();
}

class _CustomDayTagDialogState extends State<_CustomDayTagDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final clean = DayTagCodec.sanitizeTag(_controller.text);
    if (clean != null) {
      Navigator.of(context).pop(clean);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.t('tags_add_custom_title')),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: DayTagCodec.maxTagLength,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          hintText: l10n.t('tags_add_custom_hint'),
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.t('common_cancel')),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(l10n.t('common_add')),
        ),
      ],
    );
  }
}
