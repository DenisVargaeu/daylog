import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../journal/data/journal_repository.dart';

/// Bottom sheet for adding, renaming, archiving, and restoring daily habits.
class HabitsManagementSheet extends ConsumerWidget {
  const HabitsManagementSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const HabitsManagementSheet(),
    );
  }

  Future<void> _showHabitDialog(
    BuildContext context,
    WidgetRef ref, {
    HabitDefinition? existing,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => _HabitEditorDialog(existing: existing),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitsAsync = ref.watch(allHabitsProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daily habits',
                          style: theme.textTheme.headlineSmall,
                        ),
                        Text(
                          'Archive habits to hide them without losing past records.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _showHabitDialog(context, ref),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(context.l10n.t('common_new')),
                  ),
                ],
              ),
            ),
            Expanded(
              child: habitsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Error: $e')),
                data: (habits) {
                  if (habits.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(20),
                      child: EmptyStateView(
                        icon: Icons.task_alt_rounded,
                        title: 'No habits yet',
                        message:
                            'Add daily habits you want to track in your journal.',
                        actionLabel: 'Add habit',
                        onAction: () => _showHabitDialog(context, ref),
                      ),
                    );
                  }

                  final active = habits.where((h) => !h.isArchived).toList();
                  final archived = habits.where((h) => h.isArchived).toList();

                  return ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    children: [
                      if (active.isNotEmpty) ...[
                        const SectionHeader(
                          title: 'Active',
                          padding: EdgeInsets.fromLTRB(4, 4, 4, 8),
                        ),
                        ExpressiveGroup(
                          children: [
                            for (final habit in active)
                              ListTile(
                                leading:
                                    Icon(habit.icon, color: scheme.primary),
                                title: Text(habit.name),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'Edit',
                                      onPressed: () => _showHabitDialog(
                                        context,
                                        ref,
                                        existing: habit,
                                      ),
                                      icon: const Icon(Icons.edit_outlined),
                                    ),
                                    IconButton(
                                      tooltip: 'Archive',
                                      onPressed: () => ref
                                          .read(journalRepositoryProvider)
                                          .setHabitArchived(habit.id, true),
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
                          subtitle: 'Hidden from new journal entries',
                        ),
                        ExpressiveGroup(
                          children: [
                            for (final habit in archived)
                              ListTile(
                                leading: Icon(
                                  habit.icon,
                                  color: scheme.onSurfaceVariant,
                                ),
                                title: Text(
                                  habit.name,
                                  style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                trailing: TextButton(
                                  onPressed: () => ref
                                      .read(journalRepositoryProvider)
                                      .setHabitArchived(habit.id, false),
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

class _HabitEditorDialog extends ConsumerStatefulWidget {
  const _HabitEditorDialog({this.existing});

  final HabitDefinition? existing;

  @override
  ConsumerState<_HabitEditorDialog> createState() => _HabitEditorDialogState();
}

class _HabitEditorDialogState extends ConsumerState<_HabitEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late String _selectedIcon;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _selectedIcon = widget.existing?.iconKey ?? 'check';
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = ref.read(journalRepositoryProvider);
    final existing = widget.existing;
    try {
      if (existing == null) {
        await repo.createHabit(
          name: _nameController.text.trim(),
          iconKey: _selectedIcon,
        );
      } else {
        await repo.updateHabit(
          id: existing.id,
          name: _nameController.text.trim(),
          iconKey: _selectedIcon,
        );
      }
      if (mounted) Navigator.of(context).pop();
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
      title: Text(existing == null ? 'New habit' : 'Edit habit'),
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
              decoration: const InputDecoration(
                labelText: 'Habit name',
                hintText: 'e.g. Evening stretch',
              ),
              validator: DaylogValidators.validateHabitName,
            ),
            const SizedBox(height: 14),
            Text(
              context.l10n.t('common_icon'),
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
                    onSelected: (_) =>
                        setState(() => _selectedIcon = entry.key),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(context.l10n.t('common_cancel')),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(
            existing == null
                ? context.l10n.t('common_add')
                : context.l10n.t('common_save'),
          ),
        ),
      ],
    );
  }
}
