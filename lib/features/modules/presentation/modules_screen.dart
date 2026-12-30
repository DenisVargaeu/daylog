import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/section_colors.dart';
import '../../../shared/widgets/daylog_motion_widgets.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../settings/data/preferences_repository.dart';
import '../data/module_repository.dart';
import '../domain/daylog_module.dart';

/// Shows a safety preview modal before installing or updating a `.dlmod` pack.
Future<bool> showModuleInstallPreviewSheet(
  BuildContext context,
  WidgetRef ref,
  DaylogModulePackage package,
) async {
  final installed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _ModuleInstallPreviewSheet(package: package),
  );
  return installed == true;
}

class ModulesScreen extends ConsumerStatefulWidget {
  const ModulesScreen({super.key});

  static final Uri officialLibraryUri =
      Uri.parse('https://denisvarga.eu/daylog/modules.html');

  @override
  ConsumerState<ModulesScreen> createState() => _ModulesScreenState();
}

class _ModulesScreenState extends ConsumerState<ModulesScreen> {
  bool _busy = false;

  Future<void> _importModuleFile() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final picked = await FilePicker.platform.pickFiles(
        dialogTitle: context.l10n.t('modules_import_action'),
        type: FileType.any,
        withData: true,
      );
      if (picked == null || picked.files.isEmpty) return;

      final file = picked.files.single;
      String? raw;
      if (file.bytes != null) {
        if (file.bytes!.length > DaylogModulePackage.maxFileBytes) {
          throw const DaylogModuleFormatException(
            'Module file is too large (maximum 2 MB).',
          );
        }
        raw = utf8.decode(file.bytes!);
      } else if (file.path != null) {
        final ioFile = File(file.path!);
        final len = await ioFile.length();
        if (len > DaylogModulePackage.maxFileBytes) {
          throw const DaylogModuleFormatException(
            'Module file is too large (maximum 2 MB).',
          );
        }
        raw = await ioFile.readAsString();
      }

      if (raw == null || !mounted) return;
      final parsed = DaylogModuleParser.parseJsonString(raw);
      setState(() => _busy = false);
      if (!mounted) return;
      await showModuleInstallPreviewSheet(context, ref, parsed);
    } on DaylogModuleFormatException catch (e) {
      if (mounted) {
        showDaylogFeedback(context, message: e.message, isError: true);
      }
    } catch (e) {
      if (mounted) {
        showDaylogFeedback(
          context,
          message: context.l10n.tf('modules_import_error', {'error': e}),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openExportDialog() async {
    final exported = await showDialog<DaylogModulePackage>(
      context: context,
      builder: (_) => const _ExportModuleDialog(),
    );
    if (exported == null || !mounted) return;

    final exportLang = context.l10n.languageCode;
    final exportSubject =
        'Daylog module: ${exported.localizedName(exportLang)}';
    setState(() => _busy = true);
    try {
      final jsonStr = exported.toPrettyJson();
      final bytes = Uint8List.fromList(utf8.encode(jsonStr));
      final safeFileName =
          '${exported.id.replaceAll(RegExp(r'[^a-z0-9._-]'), '-')}.dlmod';

      if (Platform.isAndroid || Platform.isIOS) {
        final savedPath = await FilePicker.platform.saveFile(
          dialogTitle: context.l10n.t('modules_export_action'),
          fileName: safeFileName,
          type: FileType.any,
          bytes: bytes,
        );
        if (!mounted) return;
        if (savedPath != null) {
          showDaylogFeedback(
            context,
            message: context.l10n.tf('modules_export_saved', {
              'file': safeFileName,
            }),
          );
        }
      } else {
        final tempDir = await getTemporaryDirectory();
        final outFile = File(p.join(tempDir.path, safeFileName));
        await outFile.writeAsBytes(bytes);
        await Share.shareXFiles(
          [XFile(outFile.path)],
          subject: exportSubject,
        );
        if (mounted) {
          showDaylogFeedback(
            context,
            message: context.l10n.tf('modules_export_saved', {
              'file': safeFileName,
            }),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        showDaylogFeedback(
          context,
          message: context.l10n.tf('modules_export_error', {'error': e}),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openOfficialLibrary() async {
    try {
      final launched = await launchUrl(
        ModulesScreen.officialLibraryUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        await Clipboard.setData(
          ClipboardData(text: ModulesScreen.officialLibraryUri.toString()),
        );
        if (mounted) {
          showDaylogFeedback(
            context,
            message: context.l10n.t('modules_library_url_copied'),
          );
        }
      }
    } catch (_) {
      await Clipboard.setData(
        ClipboardData(text: ModulesScreen.officialLibraryUri.toString()),
      );
      if (mounted) {
        showDaylogFeedback(
          context,
          message: context.l10n.t('modules_library_url_copied'),
        );
      }
    }
  }

  Future<void> _confirmUninstall(InstalledDaylogModule mod) async {
    final l10n = context.l10n;
    final modName = mod.localizedName(l10n.languageCode);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.t('modules_uninstall_title')),
        content: Text(
          l10n.tf('modules_uninstall_body', {'name': modName}),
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
            child: Text(l10n.t('modules_uninstall_action')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(moduleRepositoryProvider).uninstallModule(mod.id);
    if (mounted) {
      showDaylogFeedback(
        context,
        message: l10n.tf('modules_uninstalled_msg', {'name': modName}),
        icon: Icons.delete_outline_rounded,
      );
    }
  }

  void _inspectModule(InstalledDaylogModule mod) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _ModuleDetailsSheet(module: mod),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final modulesAsync = ref.watch(installedModulesProvider);
    final bundle = ref.watch(activeModuleBundleProvider);

    final accentTone = SectionColors.habits(brightness);
    final foodTone = SectionColors.food(brightness);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('modules_title')),
        actions: [
          IconButton(
            tooltip: l10n.t('modules_export_action'),
            onPressed: _busy ? null : _openExportDialog,
            icon: const Icon(Icons.ios_share_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          // Offline hero banner
          ExpressiveSurface(
            color: scheme.surfaceContainerLow,
            showBorder: true,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ExpressiveIconBadge(
                      icon: Icons.extension_rounded,
                      size: 44,
                      iconSize: 22,
                      backgroundColor: accentTone.container,
                      foregroundColor: accentTone.onContainer,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.t('modules_hero_title'),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.t('modules_hero_sub'),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _importModuleFile,
                        icon: const Icon(Icons.file_open_outlined, size: 18),
                        label: Text(l10n.t('modules_import_action')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: _busy ? null : _openExportDialog,
                        icon: const Icon(Icons.upload_file_outlined, size: 18),
                        label: Text(l10n.t('modules_export_action')),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _openOfficialLibrary,
                    icon: const Icon(Icons.open_in_new_rounded, size: 17),
                    label: Text(l10n.t('modules_official_library_btn')),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.t('modules_offline_note'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),

          if (!bundle.isEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (bundle.foods.isNotEmpty)
                  _ModuleCountChip(
                    icon: Icons.restaurant_rounded,
                    label: l10n.tf('modules_count_foods', {
                      'n': bundle.foods.length,
                    }),
                    tone: foodTone,
                  ),
                if (bundle.sports.isNotEmpty)
                  _ModuleCountChip(
                    icon: Icons.directions_run_rounded,
                    label: l10n.tf('modules_count_sports', {
                      'n': bundle.sports.length,
                    }),
                    tone: SectionColors.activity(brightness),
                  ),
                if (bundle.habits.isNotEmpty)
                  _ModuleCountChip(
                    icon: Icons.task_alt_rounded,
                    label: l10n.tf('modules_count_habits', {
                      'n': bundle.habits.length,
                    }),
                    tone: accentTone,
                  ),
                if (bundle.caffeineDrinks.isNotEmpty)
                  _ModuleCountChip(
                    icon: Icons.coffee_rounded,
                    label: l10n.tf('modules_count_caffeine', {
                      'n': bundle.caffeineDrinks.length,
                    }),
                    tone: SectionColors.notes(brightness),
                  ),
                if (bundle.dayTags.isNotEmpty)
                  _ModuleCountChip(
                    icon: Icons.sell_outlined,
                    label: l10n.tf('modules_count_tags', {
                      'n': bundle.dayTags.length,
                    }),
                    tone: SectionColors.mood(brightness),
                  ),
              ],
            ),
          ],

          SectionHeader(
            title: l10n.t('modules_installed_section'),
            padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),

          modulesAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text('$e'),
            ),
            data: (modules) {
              if (modules.isEmpty) {
                return EmptyStateView(
                  icon: Icons.extension_outlined,
                  title: l10n.t('modules_empty_title'),
                  message: l10n.t('modules_empty_body'),
                  actionLabel: l10n.t('modules_import_action'),
                  onAction: _importModuleFile,
                  compact: true,
                );
              }
              return Column(
                children: [
                  for (final mod in modules) ...[
                    _InstalledModuleCard(
                      module: mod,
                      onToggle: (enabled) => ref
                          .read(moduleRepositoryProvider)
                          .setModuleEnabled(mod.id, enabled),
                      onInspect: () => _inspectModule(mod),
                      onUninstall: () => _confirmUninstall(mod),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _InstalledModuleCard extends StatelessWidget {
  const _InstalledModuleCard({
    required this.module,
    required this.onToggle,
    required this.onInspect,
    required this.onUninstall,
  });

  final InstalledDaylogModule module;
  final ValueChanged<bool> onToggle;
  final VoidCallback onInspect;
  final VoidCallback onUninstall;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pkg = module.package;
    final lang = l10n.languageCode;
    final modName = pkg.localizedName(lang);
    final modDesc = pkg.localizedDescription(lang);
    final tone = SectionColors.habits(theme.brightness);

    return ExpressiveSurface(
      color: scheme.surfaceContainerLow,
      showBorder: true,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressiveIconBadge(
                icon: Icons.extension_rounded,
                backgroundColor: module.isEnabled
                    ? tone.container
                    : scheme.surfaceContainerHighest,
                foregroundColor: module.isEnabled
                    ? tone.onContainer
                    : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      modName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'v${pkg.version} · ${pkg.author} · EN/SK/DE',
                      style: AppTypography.tabular(
                        theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: module.isEnabled,
                onChanged: onToggle,
              ),
            ],
          ),
          if (modDesc != null && modDesc.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              modDesc,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _buildSummaryPills(context, pkg),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: onInspect,
                icon: const Icon(Icons.visibility_outlined, size: 17),
                label: Text(l10n.t('modules_inspect_action')),
              ),
              const SizedBox(width: 6),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: scheme.error,
                ),
                onPressed: onUninstall,
                icon: const Icon(Icons.delete_outline_rounded, size: 17),
                label: Text(l10n.t('modules_uninstall_action')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

List<Widget> _buildSummaryPills(
  BuildContext context,
  DaylogModulePackage pkg,
) {
  final l10n = context.l10n;
  final b = Theme.of(context).brightness;
  return [
    if (pkg.foods.isNotEmpty)
      _ModuleCountChip(
        icon: Icons.restaurant_rounded,
        label: l10n.tf('modules_count_foods', {'n': pkg.foods.length}),
        tone: SectionColors.food(b),
      ),
    if (pkg.sports.isNotEmpty)
      _ModuleCountChip(
        icon: Icons.directions_run_rounded,
        label: l10n.tf('modules_count_sports', {'n': pkg.sports.length}),
        tone: SectionColors.activity(b),
      ),
    if (pkg.habits.isNotEmpty)
      _ModuleCountChip(
        icon: Icons.task_alt_rounded,
        label: l10n.tf('modules_count_habits', {'n': pkg.habits.length}),
        tone: SectionColors.habits(b),
      ),
    if (pkg.caffeineDrinks.isNotEmpty)
      _ModuleCountChip(
        icon: Icons.coffee_rounded,
        label: l10n.tf('modules_count_caffeine', {
          'n': pkg.caffeineDrinks.length,
        }),
        tone: SectionColors.notes(b),
      ),
    if (pkg.dayTags.isNotEmpty)
      _ModuleCountChip(
        icon: Icons.sell_outlined,
        label: l10n.tf('modules_count_tags', {'n': pkg.dayTags.length}),
        tone: SectionColors.mood(b),
      ),
  ];
}

class _ModuleCountChip extends StatelessWidget {
  const _ModuleCountChip({
    required this.icon,
    required this.label,
    required this.tone,
  });

  final IconData icon;
  final String label;
  final CategoryTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: tone.container.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: tone.onContainer),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.tabular(
              theme.textTheme.labelSmall?.copyWith(
                color: tone.onContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModuleInstallPreviewSheet extends ConsumerStatefulWidget {
  const _ModuleInstallPreviewSheet({required this.package});

  final DaylogModulePackage package;

  @override
  ConsumerState<_ModuleInstallPreviewSheet> createState() =>
      _ModuleInstallPreviewSheetState();
}

class _ModuleInstallPreviewSheetState
    extends ConsumerState<_ModuleInstallPreviewSheet> {
  bool _importHabits = true;
  bool _installing = false;

  Future<void> _install() async {
    if (_installing) return;
    setState(() => _installing = true);
    try {
      final lang = context.l10n.languageCode;
      final result =
          await ref.read(moduleRepositoryProvider).installOrUpdateModule(
                widget.package,
                importHabits: _importHabits,
                languageCode: lang,
              );
      if (!mounted) return;
      final modName = widget.package.localizedName(lang);
      Navigator.of(context).pop(true);
      showDaylogFeedback(
        context,
        message: result.wasUpdate
            ? context.l10n.tf('modules_updated_msg', {'name': modName})
            : context.l10n.tf('modules_installed_msg', {'name': modName}),
      );
    } finally {
      if (mounted) setState(() => _installing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pkg = widget.package;
    final existing = ref
        .watch(installedModulesProvider)
        .valueOrNull
        ?.any((m) => m.id == pkg.id);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              existing == true
                  ? l10n.t('modules_preview_update_title')
                  : l10n.t('modules_preview_install_title'),
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              '${pkg.localizedName(l10n.languageCode)} · v${pkg.version} · ${pkg.author} · EN/SK/DE',
              style: theme.textTheme.titleSmall?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (pkg.localizedDescription(l10n.languageCode) != null) ...[
              const SizedBox(height: 8),
              Text(
                pkg.localizedDescription(l10n.languageCode)!,
                style: theme.textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _buildSummaryPills(context, pkg),
            ),
            const SizedBox(height: 14),
            _ModuleSampleList(package: pkg, maxPerCategory: 6),
            if (pkg.habits.isNotEmpty) ...[
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.t('modules_import_habits_toggle')),
                subtitle: Text(l10n.t('modules_import_habits_sub')),
                value: _importHabits,
                onChanged: (v) => setState(() => _importHabits = v),
              ),
            ],
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 16,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.t('modules_safety_note'),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _installing
                        ? null
                        : () => Navigator.of(context).pop(false),
                    child: Text(l10n.t('common_cancel')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _installing ? null : _install,
                    child: Text(
                      existing == true
                          ? l10n.t('modules_update_btn')
                          : l10n.t('modules_install_btn'),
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

class _ModuleDetailsSheet extends StatelessWidget {
  const _ModuleDetailsSheet({required this.module});

  final InstalledDaylogModule module;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pkg = module.package;

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) => ListView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Text(
            pkg.localizedName(context.l10n.languageCode),
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 2),
          Text(
            '${pkg.id} · v${pkg.version} · ${pkg.author} · EN/SK/DE',
            style: AppTypography.tabular(
              theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          if (pkg.localizedDescription(context.l10n.languageCode) != null) ...[
            const SizedBox(height: 10),
            Text(
              pkg.localizedDescription(context.l10n.languageCode)!,
              style: theme.textTheme.bodyMedium,
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _buildSummaryPills(context, pkg),
          ),
          const SizedBox(height: 16),
          _ModuleSampleList(package: pkg, maxPerCategory: 100),
        ],
      ),
    );
  }
}

class _ModuleSampleList extends StatelessWidget {
  const _ModuleSampleList({
    required this.package,
    required this.maxPerCategory,
  });

  final DaylogModulePackage package;
  final int maxPerCategory;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    Widget section(String title, List<String> lines) {
      if (lines.isEmpty) return const SizedBox.shrink();
      final visible = lines.take(maxPerCategory).toList();
      final hidden = lines.length - visible.length;
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.labelLarge?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            for (final line in visible)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '• $line',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
              ),
            if (hidden > 0)
              Text(
                '+$hidden more…',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        section(
          l10n.tf('modules_count_foods', {'n': package.foods.length}),
          [
            for (final f in package.foods)
              '${f.localizedName(l10n.languageCode)} (${f.localizedServingLabel(l10n.languageCode)} · ~${f.caloriesPerServing} kcal)',
          ],
        ),
        section(
          l10n.tf('modules_count_sports', {'n': package.sports.length}),
          [
            for (final s in package.sports)
              '${s.localizedName(l10n.languageCode)} (~${s.approxKcalPerMinute.toStringAsFixed(1)} kcal/min)',
          ],
        ),
        section(
          l10n.tf('modules_count_habits', {'n': package.habits.length}),
          [for (final h in package.habits) h.localizedName(l10n.languageCode)],
        ),
        section(
          l10n.tf('modules_count_caffeine', {
            'n': package.caffeineDrinks.length,
          }),
          [
            for (final c in package.caffeineDrinks)
              '${c.localizedName(l10n.languageCode)} (~${c.caffeineMg} mg)',
          ],
        ),
        section(
          l10n.tf('modules_count_tags', {'n': package.dayTags.length}),
          [for (final t in package.dayTags) t.localizedName(l10n.languageCode)],
        ),
      ],
    );
  }
}

class _ExportModuleDialog extends ConsumerStatefulWidget {
  const _ExportModuleDialog();

  @override
  ConsumerState<_ExportModuleDialog> createState() =>
      _ExportModuleDialogState();
}

class _ExportModuleDialogState extends ConsumerState<_ExportModuleDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _authorController;
  late final TextEditingController _descController;
  bool _includeFoods = true;
  bool _includeHabits = true;
  bool _includeExtras = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(userPreferencesProvider);
    _nameController = TextEditingController(text: 'My Daylog Pack');
    _authorController = TextEditingController(
      text: prefs.trimmedUserName ?? 'Daylog User',
    );
    _descController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _authorController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = context.l10n.t('modules_export_name_required'));
      return;
    }
    final slug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final id = 'custom.${slug.isEmpty ? 'pack' : slug}';

    final pkg = await ref.read(moduleRepositoryProvider).buildExportModule(
          id: id,
          name: name,
          author: _authorController.text.trim().isEmpty
              ? 'Daylog User'
              : _authorController.text.trim(),
          description: _descController.text.trim().isEmpty
              ? null
              : _descController.text.trim(),
          includeCustomFoods: _includeFoods,
          includeHabits: _includeHabits,
          includeModuleExtras: _includeExtras,
        );
    if (!mounted) return;
    if (pkg.totalItemCount == 0) {
      setState(() => _error = context.l10n.t('modules_export_empty'));
      return;
    }
    Navigator.of(context).pop(pkg);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.t('modules_export_dialog_title')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: l10n.t('modules_export_name_label'),
                errorText: _error,
              ),
              onChanged: (_) => setState(() => _error = null),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _authorController,
              decoration: InputDecoration(
                labelText: l10n.t('modules_export_author_label'),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: l10n.t('modules_export_desc_label'),
              ),
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _includeFoods,
              onChanged: (v) => setState(() => _includeFoods = v ?? true),
              title: Text(l10n.t('modules_export_opt_foods')),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _includeHabits,
              onChanged: (v) => setState(() => _includeHabits = v ?? true),
              title: Text(l10n.t('modules_export_opt_habits')),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _includeExtras,
              onChanged: (v) => setState(() => _includeExtras = v ?? true),
              title: Text(l10n.t('modules_export_opt_extras')),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.t('common_cancel')),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(l10n.t('modules_export_action')),
        ),
      ],
    );
  }
}
