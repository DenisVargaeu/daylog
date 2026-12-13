import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/estimate_disclaimer_banner.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../journal/data/journal_repository.dart';
import '../../journal/presentation/widgets/food_picker_sheet.dart';

/// Bottom sheet for adding, editing, archiving, and restoring items in the
/// offline Food & Snack database.
class FoodCatalogSheet extends ConsumerStatefulWidget {
  const FoodCatalogSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const FoodCatalogSheet(),
    );
  }

  @override
  ConsumerState<FoodCatalogSheet> createState() => _FoodCatalogSheetState();
}

class _FoodCatalogSheetState extends ConsumerState<FoodCatalogSheet> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final foodsAsync = ref.watch(allFoodItemsProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final query = _searchController.text.trim().toLowerCase();

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Food & snack database',
                          style: theme.textTheme.headlineSmall,
                        ),
                        Text(
                          'Customize offline calorie estimates. Archiving preserves past logs.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => showFoodCatalogItemDialog(context, ref),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(context.l10n.t('common_new')),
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
                  hintText: 'Filter foods & snacks...',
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
            const SizedBox(height: 8),
            Expanded(
              child: foodsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Error: $e')),
                data: (items) {
                  final filtered = items.where((item) {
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
                        title: 'No food items found',
                        message:
                            'Add custom foods or snacks with approximate kcal per serving.',
                        actionLabel: 'Add food item',
                        onAction: () => showFoodCatalogItemDialog(context, ref),
                        compact: true,
                      ),
                    );
                  }

                  final active = filtered.where((f) => !f.isArchived).toList();
                  final archived = filtered.where((f) => f.isArchived).toList();

                  return ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    children: [
                      const EstimateDisclaimerBanner(compact: true),
                      const SizedBox(height: 12),
                      if (active.isNotEmpty) ...[
                        const SectionHeader(
                          title: 'Active items',
                          padding: EdgeInsets.fromLTRB(4, 4, 4, 8),
                        ),
                        ExpressiveGroup(
                          children: [
                            for (final item in active)
                              ListTile(
                                leading: Icon(
                                  item.category.icon,
                                  color: scheme.primary,
                                ),
                                title: Text(item.name),
                                subtitle: Text(
                                  '${item.servingLabel} · ~${item.caloriesPerServing} kcal${item.isCustom ? ' · Custom' : ''}',
                                  style: AppTypography.tabular(
                                    theme.textTheme.bodySmall,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'Edit',
                                      onPressed: () =>
                                          showFoodCatalogItemDialog(
                                        context,
                                        ref,
                                        existing: item,
                                      ),
                                      icon: const Icon(Icons.edit_outlined),
                                    ),
                                    IconButton(
                                      tooltip: 'Archive',
                                      onPressed: () => ref
                                          .read(journalRepositoryProvider)
                                          .setFoodItemArchived(item.id, true),
                                      icon: const Icon(Icons.archive_outlined),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                      if (archived.isNotEmpty) ...[
                        const SectionHeader(
                          title: 'Archived',
                          subtitle: 'Hidden from the daily food picker',
                        ),
                        ExpressiveGroup(
                          children: [
                            for (final item in archived)
                              ListTile(
                                leading: Icon(
                                  item.category.icon,
                                  color: scheme.onSurfaceVariant,
                                ),
                                title: Text(
                                  item.name,
                                  style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                subtitle: Text(
                                  '${item.servingLabel} · ~${item.caloriesPerServing} kcal',
                                ),
                                trailing: TextButton(
                                  onPressed: () => ref
                                      .read(journalRepositoryProvider)
                                      .setFoodItemArchived(item.id, false),
                                  child: Text(
                                      context.l10n.t('backup_restore_action')),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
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
