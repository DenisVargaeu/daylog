import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_shapes.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/section_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/models/food_item.dart';
import '../../../../shared/widgets/empty_state_view.dart';
import '../../../../shared/widgets/estimate_disclaimer_banner.dart';
import '../../../modules/data/module_repository.dart';
import '../../data/journal_repository.dart';

/// Shared dialog for creating or editing an entry in the offline Food & Snack DB.
Future<FoodCatalogItem?> showFoodCatalogItemDialog(
  BuildContext context,
  WidgetRef ref, {
  FoodCatalogItem? existing,
  String? initialName,
}) {
  return showDialog<FoodCatalogItem>(
    context: context,
    builder: (_) => _FoodCatalogItemDialog(
      existing: existing,
      initialName: initialName,
    ),
  );
}

class _FoodCatalogItemDialog extends ConsumerStatefulWidget {
  const _FoodCatalogItemDialog({this.existing, this.initialName});

  final FoodCatalogItem? existing;
  final String? initialName;

  @override
  ConsumerState<_FoodCatalogItemDialog> createState() =>
      _FoodCatalogItemDialogState();
}

class _FoodCatalogItemDialogState
    extends ConsumerState<_FoodCatalogItemDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _servingController;
  late final TextEditingController _caloriesController;
  late FoodCategory _selectedCategory;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existing?.name ?? widget.initialName ?? '',
    );
    _servingController = TextEditingController(
      text: widget.existing?.servingLabel ?? '1 serving',
    );
    _caloriesController = TextEditingController(
      text: widget.existing != null
          ? widget.existing!.caloriesPerServing.toString()
          : '',
    );
    _selectedCategory = widget.existing?.category ?? FoodCategory.snack;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _servingController.dispose();
    _caloriesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final repo = ref.read(journalRepositoryProvider);
    final kcal = int.parse(_caloriesController.text.trim());
    final existing = widget.existing;
    try {
      if (existing == null) {
        final created = await repo.createFoodItem(
          name: _nameController.text.trim(),
          category: _selectedCategory,
          servingLabel: _servingController.text.trim(),
          caloriesPerServing: kcal,
        );
        if (mounted) Navigator.of(context).pop(created);
      } else {
        await repo.updateFoodItem(
          id: existing.id,
          name: _nameController.text.trim(),
          category: _selectedCategory,
          servingLabel: _servingController.text.trim(),
          caloriesPerServing: kcal,
        );
        if (mounted) {
          Navigator.of(context).pop(
            FoodCatalogItem(
              id: existing.id,
              name: _nameController.text.trim(),
              category: _selectedCategory,
              servingLabel: _servingController.text.trim(),
              caloriesPerServing: kcal,
              isCustom: existing.isCustom,
              isArchived: existing.isArchived,
              createdAt: existing.createdAt,
            ),
          );
        }
      }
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
    final existing = widget.existing;
    return AlertDialog(
      title: Text(existing == null ? 'Add food or snack' : 'Edit food item'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: existing == null,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  hintText: 'e.g. Dark chocolate, Sandwich',
                ),
                validator: DaylogValidators.validateFoodName,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _servingController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Serving size',
                  hintText: 'e.g. 1 bar (40 g), 100 g, 1 bowl',
                ),
                validator: DaylogValidators.validateServingLabel,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _caloriesController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Approx. calories per serving',
                  hintText: 'e.g. 220',
                  suffixText: 'kcal',
                ),
                validator: DaylogValidators.validateCaloriesPerServing,
              ),
              const SizedBox(height: 14),
              Text(
                'Category',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final cat in FoodCategory.values)
                    ChoiceChip(
                      selected: _selectedCategory == cat,
                      showCheckmark: false,
                      avatar: Icon(cat.icon, size: 16),
                      label: Text(cat.label),
                      onSelected: (_) =>
                          setState(() => _selectedCategory = cat),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Values are personal rough estimates for your journal, not medical or nutritional advice.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(context.l10n.t('common_cancel')),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(existing == null ? 'Save food' : 'Update'),
        ),
      ],
    );
  }
}

/// Modal bottom sheet to pick a food/snack from the local DB (or add a new one)
/// and specify how many servings were eaten, or edit an existing daily food log.
class FoodPickerSheet extends ConsumerStatefulWidget {
  const FoodPickerSheet({super.key, this.initial});

  final FoodLogItem? initial;

  static Future<FoodLogItem?> show(
    BuildContext context, {
    FoodLogItem? initial,
  }) {
    return showModalBottomSheet<FoodLogItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FoodPickerSheet(initial: initial),
    );
  }

  @override
  ConsumerState<FoodPickerSheet> createState() => _FoodPickerSheetState();
}

class _FoodPickerSheetState extends ConsumerState<FoodPickerSheet> {
  final _searchController = TextEditingController();
  final _servingsController = TextEditingController(text: '1');
  final _noteController = TextEditingController();
  final _quantityFormKey = GlobalKey<FormState>();

  FoodCategory? _selectedCategory;
  FoodCatalogItem? _pickedItem;
  bool _isEditingExisting = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      _isEditingExisting = true;
      _servingsController.text = initial.servings == initial.servings.round()
          ? initial.servings.toInt().toString()
          : initial.servings.toStringAsFixed(1);
      _noteController.text = initial.note ?? '';
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _servingsController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  double get _currentServings {
    final parsed =
        double.tryParse(_servingsController.text.trim().replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) return 0;
    return parsed;
  }

  int get _activeCaloriesPerServing {
    if (_pickedItem != null) return _pickedItem!.caloriesPerServing;
    return widget.initial?.caloriesPerServing ?? 0;
  }

  int get _computedTotalCalories =>
      (_activeCaloriesPerServing * _currentServings).round();

  void _selectCatalogItem(FoodCatalogItem item) {
    setState(() {
      _pickedItem = item;
      _servingsController.text = '1';
      _noteController.clear();
    });
  }

  void _submitQuantity() {
    if (!_quantityFormKey.currentState!.validate()) return;
    final servings =
        double.parse(_servingsController.text.trim().replaceAll(',', '.'));
    final note = _noteController.text.trim();

    if (_pickedItem != null) {
      final item = _pickedItem!;
      Navigator.of(context).pop(
        FoodLogItem.fromCatalog(
          item,
          servings: servings,
          note: note.isEmpty ? null : note,
        ),
      );
    } else if (widget.initial != null) {
      final initial = widget.initial!;
      Navigator.of(context).pop(
        initial.copyWith(
          servings: servings,
          totalCalories: (initial.caloriesPerServing * servings).round(),
          note: note.isEmpty ? null : note,
          clearNote: note.isEmpty,
        ),
      );
    }
  }

  Future<void> _createAndPickNewFood() async {
    final created = await showFoodCatalogItemDialog(
      context,
      ref,
      initialName: _searchController.text.trim().isNotEmpty
          ? _searchController.text.trim()
          : null,
    );
    if (created != null && mounted) {
      _selectCatalogItem(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isEditingExisting || _pickedItem != null) {
      return _buildQuantityStep(context);
    }
    return _buildCatalogPicker(context);
  }

  Widget _buildQuantityStep(BuildContext context) {
    final theme = Theme.of(context);
    final foodTone = SectionColors.food(theme.brightness);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final foodName = _pickedItem?.name ?? widget.initial!.foodName;
    final servingLabel =
        _pickedItem?.servingLabel ?? widget.initial!.servingLabel;
    final kcalPerServing = _activeCaloriesPerServing;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _quantityFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  if (!_isEditingExisting)
                    IconButton(
                      onPressed: () => setState(() => _pickedItem = null),
                      tooltip: 'Back to food list',
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          foodName,
                          style: theme.textTheme.headlineSmall,
                        ),
                        Text(
                          '$servingLabel · ~$kcalPerServing kcal per serving',
                          style: AppTypography.tabular(
                            theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                context.l10n.t('food_how_much'),
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in const [0.5, 1.0, 1.5, 2.0, 3.0])
                    ActionChip(
                      label: Text(
                        preset == preset.roundToDouble()
                            ? '${preset.toInt()}×'
                            : '${preset.toStringAsFixed(1)}×',
                      ),
                      onPressed: () {
                        setState(() {
                          _servingsController.text =
                              preset == preset.roundToDouble()
                                  ? preset.toInt().toString()
                                  : preset.toStringAsFixed(1);
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _servingsController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Servings',
                  suffixText: '× ($servingLabel)',
                ),
                validator: DaylogValidators.validateServingsInput,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: foodTone.container.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(AppShapes.inputRadius),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.restaurant_menu_rounded,
                      size: 20,
                      color: foodTone.onContainer,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Estimated intake: ~$_computedTotalCalories kcal',
                        style: AppTypography.tabular(
                          theme.textTheme.titleSmall?.copyWith(
                            color: foodTone.onContainer,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const EstimateDisclaimerBanner(
                compact: true,
                text:
                    'Not medical or nutritional advice. Calorie values are rough estimates only and are never exact.',
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _noteController,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 140,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  hintText: 'e.g. Afternoon snack, homemade',
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(context.l10n.t('common_cancel')),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: _submitQuantity,
                      child: Text(
                        _isEditingExisting ? 'Update' : 'Add to day',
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

  Widget _buildCatalogPicker(BuildContext context) {
    final foodsAsync = ref.watch(activeFoodItemsProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final query = _searchController.text.trim().toLowerCase();

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 14, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.t('food_picker_title'),
                          style: theme.textTheme.headlineSmall,
                        ),
                        Text(
                          context.l10n.t('settings_food_db_sub'),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: _createAndPickNewFood,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(context.l10n.t('common_add')),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: context.l10n.t('food_picker_search'),
                  suffixIcon: query.isNotEmpty
                      ? IconButton(
                          onPressed: () =>
                              setState(() => _searchController.clear()),
                          icon: const Icon(Icons.close_rounded),
                        )
                      : null,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      selected: _selectedCategory == null,
                      label: Text(context.l10n.t('common_all')),
                      onSelected: (_) =>
                          setState(() => _selectedCategory = null),
                    ),
                  ),
                  for (final cat in FoodCategory.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        selected: _selectedCategory == cat,
                        showCheckmark: false,
                        avatar: Icon(cat.icon, size: 16),
                        label: Text(context.l10n.foodCategoryLabel(cat)),
                        onSelected: (selected) => setState(
                          () => _selectedCategory = selected ? cat : null,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: foodsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) =>
                    Center(child: Text('Unable to load food DB: $e')),
                data: (dbItems) {
                  final bundle = ref.watch(activeModuleBundleProvider);
                  final existingLower = {
                    for (final f in dbItems) f.name.toLowerCase(),
                  };
                  final moduleItems = bundle.toSyntheticFoodCatalogItems(
                    langCode: context.l10n.languageCode,
                    existingLowerNames: existingLower,
                  );
                  final items = moduleItems.isEmpty
                      ? dbItems
                      : [...dbItems, ...moduleItems];
                  final filtered = items.where((item) {
                    if (_selectedCategory != null &&
                        item.category != _selectedCategory) {
                      return false;
                    }
                    if (query.isEmpty) return true;
                    return item.name.toLowerCase().contains(query) ||
                        item.servingLabel.toLowerCase().contains(query) ||
                        item.category.label.toLowerCase().contains(query);
                  }).toList();

                  if (filtered.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(20),
                      child: EmptyStateView(
                        icon: Icons.restaurant_outlined,
                        title: 'No matching foods',
                        message:
                            'Add your own food or snack with approximate calories to your offline library.',
                        actionLabel: 'Create food item',
                        onAction: _createAndPickNewFood,
                        compact: true,
                      ),
                    );
                  }

                  return ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: filtered.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      if (index == filtered.length) {
                        return const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: EstimateDisclaimerBanner(compact: true),
                        );
                      }
                      final item = filtered[index];
                      final foodTone = SectionColors.food(theme.brightness);
                      return Material(
                        color: scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _selectCatalogItem(item),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: foodTone.container,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    item.category.icon,
                                    size: 19,
                                    color: foodTone.onContainer,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(color: scheme.onSurface),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${item.servingLabel} · ${item.category.label}${item.isCustom ? ' · Custom' : ''}',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '~${item.caloriesPerServing} kcal',
                                  style: AppTypography.tabular(
                                    theme.textTheme.labelLarge?.copyWith(
                                      color: foodTone.accent,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 20,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
