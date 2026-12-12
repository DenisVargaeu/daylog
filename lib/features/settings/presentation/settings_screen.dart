import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/theme/section_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/version/app_version.dart';
import '../../../shared/models/user_preferences.dart';
import '../../../shared/widgets/daylog_logo.dart';
import '../../../shared/widgets/expressive_loading_screen.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../journal/data/journal_repository.dart';
import '../data/backup_service.dart';
import '../data/preferences_repository.dart';
import 'food_catalog_sheet.dart';
import 'habits_management_sheet.dart';

final backupServiceProvider = Provider<BackupService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final repo = ref.watch(journalRepositoryProvider);
  return BackupService(db, repo);
});

final databaseStatsProvider = FutureProvider<DatabaseStats>((ref) {
  ref.watch(allRecordsProvider);
  ref.watch(allHabitsProvider);
  return ref.watch(backupServiceProvider).getDatabaseStats();
});

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _busy = false;

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _exportJson() async {
    setState(() => _busy = true);
    try {
      final service = ref.read(backupServiceProvider);
      final jsonText = await service.buildJsonExport();
      final bytes = Uint8List.fromList(utf8.encode(jsonText));
      final fileName =
          'daylog-export-${DaylogDateUtils.toDateKey(DateTime.now())}.json';

      if (Platform.isAndroid || Platform.isIOS) {
        final savedPath = await FilePicker.platform.saveFile(
          dialogTitle: 'Export Daylog JSON',
          fileName: fileName,
          type: FileType.custom,
          allowedExtensions: const ['json'],
          bytes: bytes,
        );
        if (savedPath != null) {
          _showMessage('Exported JSON successfully');
        } else {
          // Offer share sheet fallback if user dismissed SAF picker? No, cancel means cancel.
          _showMessage('Export cancelled');
        }
      } else {
        final tempDir = await getTemporaryDirectory();
        final file = File(p.join(tempDir.path, fileName));
        await file.writeAsBytes(bytes);
        await Share.shareXFiles([XFile(file.path)], text: 'Daylog JSON export');
        _showMessage('Export written to ${file.path}');
      }
    } catch (error) {
      _showMessage('Export failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareJsonExport() async {
    setState(() => _busy = true);
    try {
      final service = ref.read(backupServiceProvider);
      final jsonText = await service.buildJsonExport();
      final tempDir = await getTemporaryDirectory();
      final fileName =
          'daylog-export-${DaylogDateUtils.toDateKey(DateTime.now())}.json';
      final file = File(p.join(tempDir.path, fileName));
      await file.writeAsString(jsonText);
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/json')],
        subject: 'Daylog journal export',
      );
    } catch (error) {
      _showMessage('Could not share export: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importJson() async {
    setState(() => _busy = true);
    try {
      final picked = await FilePicker.platform.pickFiles(
        dialogTitle: 'Select Daylog JSON export',
        type: FileType.custom,
        allowedExtensions: const ['json'],
        withData: true,
      );
      if (picked == null || picked.files.isEmpty) {
        return;
      }

      final file = picked.files.single;
      String rawContent;
      if (file.bytes != null) {
        rawContent = utf8.decode(file.bytes!);
      } else if (file.path != null) {
        rawContent = await File(file.path!).readAsString();
      } else {
        throw const BackupFormatException('Could not read selected file.');
      }

      final service = ref.read(backupServiceProvider);
      final parsed = service.parseJsonExport(rawContent);

      if (!mounted) return;
      setState(() => _busy = false);

      final mode = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Import Daylog data'),
          content: Text(
            'Found ${parsed.records.length} ${parsed.records.length == 1 ? 'entry' : 'entries'} and ${parsed.habits.length} ${parsed.habits.length == 1 ? 'habit' : 'habits'}.\n\n'
            'Merge adds imported entries and updates matching dates while keeping other existing days. Replace clears current data first.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop('replace'),
              child: const Text('Replace all'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop('merge'),
              child: const Text('Merge'),
            ),
          ],
        ),
      );

      if (mode == null) return;
      setState(() => _busy = true);
      await service.applyJsonImport(
        parsed,
        replaceExisting: mode == 'replace',
      );
      ref.invalidate(databaseStatsProvider);
      _showMessage(
        'Imported ${parsed.records.length} ${parsed.records.length == 1 ? 'entry' : 'entries'}',
      );
    } catch (error) {
      _showMessage('Import failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _backupSqlite() async {
    setState(() => _busy = true);
    try {
      final service = ref.read(backupServiceProvider);
      final backupFile = await service.createTemporarySqliteBackup();
      final bytes = await backupFile.readAsBytes();
      final fileName = p.basename(backupFile.path);

      if (Platform.isAndroid || Platform.isIOS) {
        final savedPath = await FilePicker.platform.saveFile(
          dialogTitle: 'Save SQLite database backup',
          fileName: fileName,
          type: FileType.any,
          bytes: bytes,
        );
        if (savedPath != null) {
          _showMessage('Database backup saved');
        } else {
          _showMessage('Backup cancelled');
        }
      } else {
        await Share.shareXFiles(
          [XFile(backupFile.path)],
          subject: 'Daylog SQLite backup',
        );
        _showMessage('Database backup created at ${backupFile.path}');
      }
    } catch (error) {
      _showMessage('Database backup failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreSqlite() async {
    setState(() => _busy = true);
    try {
      final picked = await FilePicker.platform.pickFiles(
        dialogTitle: 'Select Daylog SQLite backup',
        type: FileType.any,
      );
      if (picked == null ||
          picked.files.isEmpty ||
          picked.files.single.path == null) {
        return;
      }

      final candidate = File(picked.files.single.path!);
      final service = ref.read(backupServiceProvider);
      await service.validateSqliteBackupFile(candidate);

      if (!mounted) return;
      setState(() => _busy = false);

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Restore database backup?'),
          content: const Text(
            'This replaces your current local journal database with the selected SQLite backup file. Consider exporting a backup first.',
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
              child: const Text('Restore'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;

      setState(() => _busy = true);
      await service.restoreSqliteBackup(candidate);
      // Increment database epoch so Riverpod reopens the restored database.
      ref.read(databaseEpochProvider.notifier).state++;
      _showMessage('Database restored successfully');
    } catch (error) {
      _showMessage('Restore failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(userPreferencesProvider);
    final prefsNotifier = ref.read(userPreferencesProvider.notifier);
    final statsAsync = ref.watch(databaseStatsProvider);
    final versionInfo =
        ref.watch(appVersionProvider).valueOrNull ?? AppVersionInfo.fallback;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
            children: [
              ExpressiveSurface(
                radius: 26,
                color: scheme.primaryContainer.withValues(alpha: 0.65),
                showBorder: false,
                padding: const EdgeInsets.all(18),
                onTap: () => context.push('/settings/about'),
                child: Row(
                  children: [
                    const DaylogLogo(size: 50, useThemeColors: true),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Daylog',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: scheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.onPrimaryContainer
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'v${versionInfo.displayVersion}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onPrimaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          statsAsync.when(
                            loading: () => Text(
                              'Offline journal · stored locally on device',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onPrimaryContainer
                                    .withValues(alpha: 0.85),
                              ),
                            ),
                            error: (_, __) => Text(
                              'Offline journal · stored locally on device',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onPrimaryContainer
                                    .withValues(alpha: 0.85),
                              ),
                            ),
                            data: (stats) => Text(
                              '${stats.entryCount} ${stats.entryCount == 1 ? 'entry' : 'entries'} · ${stats.formattedSize} · 100% offline',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onPrimaryContainer
                                    .withValues(alpha: 0.85),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: scheme.onPrimaryContainer,
                    ),
                  ],
                ),
              ),
              const SectionHeader(
                title: 'Appearance',
                padding: EdgeInsets.fromLTRB(4, 18, 4, 10),
              ),
              ExpressiveGroup(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Theme',
                            style: theme.textTheme.titleSmall
                                ?.copyWith(color: scheme.onSurface)),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<ThemeMode>(
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(
                                value: ThemeMode.system,
                                icon: Icon(Icons.brightness_auto_rounded,
                                    size: 18),
                                label: Text('System'),
                              ),
                              ButtonSegment(
                                value: ThemeMode.light,
                                icon: Icon(Icons.light_mode_outlined, size: 18),
                                label: Text('Light'),
                              ),
                              ButtonSegment(
                                value: ThemeMode.dark,
                                icon: Icon(Icons.dark_mode_outlined, size: 18),
                                label: Text('Dark'),
                              ),
                            ],
                            selected: {prefs.themeMode},
                            onSelectionChanged: (s) =>
                                prefsNotifier.setThemeMode(s.first),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SwitchListTile(
                    secondary: const ExpressiveIconBadge(
                      icon: Icons.palette_outlined,
                    ),
                    title: const Text('Dynamic color'),
                    subtitle: const Text(
                      'Match wallpaper colors on Android 12 and newer',
                    ),
                    value: prefs.useDynamicColor,
                    onChanged: prefsNotifier.setUseDynamicColor,
                  ),
                ],
              ),
              const SectionHeader(title: 'Units'),
              ExpressiveGroup(
                children: [
                  _UnitPreferenceTile<WeightUnit>(
                    icon: Icons.monitor_weight_outlined,
                    title: 'Weight',
                    value: prefs.weightUnit,
                    options: const [
                      (WeightUnit.kg, 'kg'),
                      (WeightUnit.lb, 'lb'),
                    ],
                    onChanged: prefsNotifier.setWeightUnit,
                  ),
                  _UnitPreferenceTile<HeightUnit>(
                    icon: Icons.straighten_rounded,
                    title: 'Height',
                    value: prefs.heightUnit,
                    options: const [
                      (HeightUnit.cm, 'cm'),
                      (HeightUnit.ftIn, 'ft/in'),
                    ],
                    onChanged: prefsNotifier.setHeightUnit,
                  ),
                  _UnitPreferenceTile<HydrationUnit>(
                    icon: Icons.water_drop_outlined,
                    title: 'Hydration',
                    value: prefs.hydrationUnit,
                    options: const [
                      (HydrationUnit.ml, 'ml / L'),
                      (HydrationUnit.flOz, 'fl oz'),
                    ],
                    onChanged: prefsNotifier.setHydrationUnit,
                  ),
                ],
              ),
              const SectionHeader(title: 'Journal'),
              ExpressiveGroup(
                children: [
                  ListTile(
                    leading: ExpressiveIconBadge(
                      icon: Icons.task_alt_rounded,
                      backgroundColor:
                          SectionColors.habits(theme.brightness).container,
                      foregroundColor:
                          SectionColors.habits(theme.brightness).onContainer,
                    ),
                    title: const Text('Manage daily habits'),
                    subtitle: const Text('Create, rename, or archive habits'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => HabitsManagementSheet.show(context),
                  ),
                  ListTile(
                    leading: ExpressiveIconBadge(
                      icon: Icons.restaurant_rounded,
                      backgroundColor:
                          SectionColors.food(theme.brightness).container,
                      foregroundColor:
                          SectionColors.food(theme.brightness).onContainer,
                    ),
                    title: const Text('Food & snack database'),
                    subtitle: const Text(
                      'Add custom foods or edit approx. kcal estimates',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => FoodCatalogSheet.show(context),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ExpressiveIconBadge(
                              icon: Icons.bolt_rounded,
                              backgroundColor:
                                  SectionColors.activity(theme.brightness)
                                      .container,
                              foregroundColor:
                                  SectionColors.activity(theme.brightness)
                                      .onContainer,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Activity ideas',
                                    style: theme.textTheme.bodyLarge,
                                  ),
                                  Text(
                                    prefs.suggestionMode.description,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<ActivitySuggestionMode>(
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(
                                value: ActivitySuggestionMode.balance,
                                label: Text('Balance'),
                              ),
                              ButtonSegment(
                                value: ActivitySuggestionMode.extra,
                                label: Text('Extra active'),
                              ),
                              ButtonSegment(
                                value: ActivitySuggestionMode.off,
                                label: Text('Off'),
                              ),
                            ],
                            selected: {prefs.suggestionMode},
                            onSelectionChanged: (s) =>
                                prefsNotifier.setSuggestionMode(s.first),
                          ),
                        ),
                        if (prefs.suggestionMode ==
                            ActivitySuggestionMode.extra) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Extra activity margin beyond logged food',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: [
                              for (final margin in const [100, 200, 300])
                                ChoiceChip(
                                  selected:
                                      prefs.extraActivityMarginKcal == margin,
                                  showCheckmark: false,
                                  selectedColor:
                                      SectionColors.activity(theme.brightness)
                                          .container,
                                  labelStyle:
                                      theme.textTheme.labelLarge?.copyWith(
                                    color:
                                        prefs.extraActivityMarginKcal == margin
                                            ? SectionColors.activity(
                                                theme.brightness,
                                              ).onContainer
                                            : scheme.onSurface,
                                  ),
                                  label: Text('-$margin kcal'),
                                  onSelected: (_) => prefsNotifier
                                      .setExtraActivityMarginKcal(margin),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SectionHeader(
                title: 'Data & backup',
                subtitle: 'Offline export, import, and SQLite snapshots',
              ),
              ExpressiveGroup(
                children: [
                  ListTile(
                    leading: const ExpressiveIconBadge(
                      icon: Icons.file_upload_outlined,
                    ),
                    title: const Text('Export journal (JSON)'),
                    subtitle: const Text('Save a human-readable JSON archive'),
                    trailing: IconButton(
                      tooltip: 'Share JSON',
                      onPressed: _busy ? null : _shareJsonExport,
                      icon: const Icon(Icons.share_outlined),
                    ),
                    onTap: _busy ? null : _exportJson,
                  ),
                  ListTile(
                    leading: const ExpressiveIconBadge(
                      icon: Icons.file_download_outlined,
                    ),
                    title: const Text('Import journal (JSON)'),
                    subtitle:
                        const Text('Merge or replace from a Daylog JSON file'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _busy ? null : _importJson,
                  ),
                  ListTile(
                    leading: const ExpressiveIconBadge(
                      icon: Icons.storage_rounded,
                    ),
                    title: const Text('Back up SQLite database'),
                    subtitle: const Text('Create a complete .sqlite snapshot'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _busy ? null : _backupSqlite,
                  ),
                  ListTile(
                    leading: const ExpressiveIconBadge(
                      icon: Icons.restore_rounded,
                    ),
                    title: const Text('Restore SQLite backup'),
                    subtitle:
                        const Text('Replace local database from a backup file'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _busy ? null : _restoreSqlite,
                  ),
                ],
              ),
              const SectionHeader(title: 'Privacy & app info'),
              ExpressiveGroup(
                children: [
                  ListTile(
                    leading: const ExpressiveIconBadge(
                      icon: Icons.auto_awesome_outlined,
                    ),
                    title: const Text('First-time setup guide'),
                    subtitle: const Text(
                      'Review theme, units, Activity Ideas, and habits',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/setup?replay=true'),
                  ),
                  ListTile(
                    leading: const ExpressiveIconBadge(
                      icon: Icons.shield_outlined,
                    ),
                    title: const Text('Privacy information'),
                    subtitle: const Text(
                        'Offline-first, zero tracking, local storage'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/settings/privacy'),
                  ),
                  ListTile(
                    leading: const DaylogLogo(size: 36, useThemeColors: false),
                    title: const Text('About Daylog'),
                    subtitle: statsAsync.when(
                      loading: () => Text(
                        'Version ${versionInfo.displayVersion} · Made by Denis Varga',
                      ),
                      error: (_, __) => Text(
                        'Version ${versionInfo.displayVersion} · Made by Denis Varga',
                      ),
                      data: (stats) => Text(
                        'Version ${versionInfo.displayVersion} · ${stats.entryCount} ${stats.entryCount == 1 ? 'entry' : 'entries'} · ${stats.formattedSize}',
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/settings/about'),
                  ),
                ],
              ),
            ],
          ),
          if (_busy)
            Positioned.fill(
              child: ColoredBox(
                color: scheme.scrim.withValues(alpha: 0.28),
                child: const Center(
                  child: ExpressiveLoadingIndicator(size: 56),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _UnitPreferenceTile<T> extends StatelessWidget {
  const _UnitPreferenceTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          ExpressiveIconBadge(icon: icon),
          const SizedBox(width: 14),
          Expanded(
            child: Text(title, style: theme.textTheme.bodyLarge),
          ),
          SegmentedButton<T>(
            showSelectedIcon: false,
            segments: [
              for (final opt in options)
                ButtonSegment(value: opt.$1, label: Text(opt.$2)),
            ],
            selected: {value},
            onSelectionChanged: (s) => onChanged(s.first),
          ),
        ],
      ),
    );
  }
}
