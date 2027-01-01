import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/section_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../core/version/app_version.dart';
import '../../../shared/models/user_preferences.dart';
import '../../../shared/widgets/daylog_logo.dart';
import '../../../shared/widgets/expressive_loading_screen.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../analytics/presentation/widgets/weight_goal_widgets.dart';
import '../../dashboard/presentation/customize_dashboard_sheet.dart';
import '../../journal/data/journal_repository.dart';
import '../../security/data/app_lock_service.dart';
import '../../security/presentation/pin_setup_sheet.dart';
import '../../widget/data/home_widget_service.dart';
import '../data/backup_service.dart';
import '../data/encrypted_backup_service.dart';
import '../data/preferences_repository.dart';
import 'daily_targets_sheet.dart';
import 'encrypted_backup_dialog.dart';
import 'food_catalog_sheet.dart';
import 'habits_management_sheet.dart';
import 'theme_picker_widgets.dart';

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

String _encryptBackupIsolate(({String rawJson, String password}) args) {
  return EncryptedBackupService.encryptJson(
    rawJson: args.rawJson,
    password: args.password,
  );
}

String _decryptBackupIsolate(({String envelope, String password}) args) {
  return EncryptedBackupService.decryptJson(
    encryptedEnvelope: args.envelope,
    password: args.password,
  );
}

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _busy = false;

  final _unitsKey = GlobalKey();
  final _journalKey = GlobalKey();
  final _securityKey = GlobalKey();
  final _widgetKey = GlobalKey();
  final _backupKey = GlobalKey();

  void _jumpTo(GlobalKey key) {
    final target = key.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      alignment: 0.05,
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _exportEncryptedBackup() async {
    final dialogTitle = context.l10n.t('settings_export_encrypted');
    final password = await EncryptedBackupPasswordDialog.showForExport(context);
    if (password == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final service = ref.read(backupServiceProvider);
      final jsonText = await service.buildJsonExport();
      final encryptedText = await compute(
        _encryptBackupIsolate,
        (rawJson: jsonText, password: password),
      );
      final bytes = Uint8List.fromList(utf8.encode(encryptedText));
      final fileName =
          'daylog-backup-${DaylogDateUtils.toDateKey(DateTime.now())}.dlbak';

      if (Platform.isAndroid || Platform.isIOS) {
        final savedPath = await FilePicker.platform.saveFile(
          dialogTitle: dialogTitle,
          fileName: fileName,
          type: FileType.any,
          bytes: bytes,
        );
        if (!mounted) return;
        if (savedPath != null) {
          _showMessage(context.l10n.t('enc_backup_export_ok'));
        } else {
          _showMessage(context.l10n.t('backup_export_cancelled'));
        }
      } else {
        final tempDir = await getTemporaryDirectory();
        final file = File(p.join(tempDir.path, fileName));
        await file.writeAsBytes(bytes);
        await Share.shareXFiles(
          [XFile(file.path)],
          subject: 'Daylog encrypted backup (.dlbak)',
        );
        if (mounted) _showMessage(context.l10n.t('enc_backup_export_ok'));
      }
    } catch (error) {
      if (mounted) {
        _showMessage(context.l10n.tf('backup_export_failed', {'error': error}));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importEncryptedBackup() async {
    setState(() => _busy = true);
    try {
      final picked = await FilePicker.platform.pickFiles(
        dialogTitle: context.l10n.t('settings_import_encrypted'),
        type: FileType.any,
        withData: true,
      );
      if (picked == null || picked.files.isEmpty) return;

      final file = picked.files.single;
      final String rawEnvelope;
      if (file.bytes != null) {
        rawEnvelope = utf8.decode(file.bytes!);
      } else if (file.path != null) {
        rawEnvelope = await File(file.path!).readAsString();
      } else {
        throw const EncryptedBackupException('Could not read selected file.');
      }

      if (!EncryptedBackupService.looksLikeEncryptedBackup(rawEnvelope)) {
        throw const EncryptedBackupException(
          'Selected file is not a Daylog encrypted backup (.dlbak).',
        );
      }

      if (!mounted) return;
      setState(() => _busy = false);

      final password =
          await EncryptedBackupPasswordDialog.showForImport(context);
      if (password == null || !mounted) return;

      setState(() => _busy = true);
      final decryptedJson = await compute(
        _decryptBackupIsolate,
        (envelope: rawEnvelope, password: password),
      );

      final service = ref.read(backupServiceProvider);
      final parsed = service.parseJsonExport(decryptedJson);

      if (!mounted) return;
      setState(() => _busy = false);

      final l10n = context.l10n;
      final mode = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.t('backup_import_title')),
          content: Text(
            l10n.tf('backup_import_body', {
              'entries': l10n.entriesCount(parsed.records.length),
              'habits': l10n.habitsCount(parsed.habits.length),
            }),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.t('common_cancel')),
            ),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop('replace'),
              child: Text(l10n.t('backup_replace_all')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop('merge'),
              child: Text(l10n.t('backup_merge')),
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
      if (mounted) {
        _showMessage(
          context.l10n.tf('backup_imported_msg', {
            'entries': context.l10n.entriesCount(parsed.records.length),
          }),
        );
      }
    } on EncryptedBackupException catch (error) {
      if (mounted) {
        _showMessage(
          error.isAuthenticationError
              ? context.l10n.t('enc_backup_wrong_password')
              : context.l10n.tf('backup_import_failed', {'error': error}),
        );
      }
    } catch (error) {
      if (mounted) {
        _showMessage(context.l10n.tf('backup_import_failed', {'error': error}));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
        if (!mounted) return;
        if (savedPath != null) {
          _showMessage(context.l10n.t('backup_export_ok'));
        } else {
          _showMessage(context.l10n.t('backup_export_cancelled'));
        }
      } else {
        final tempDir = await getTemporaryDirectory();
        final file = File(p.join(tempDir.path, fileName));
        await file.writeAsBytes(bytes);
        await Share.shareXFiles([XFile(file.path)], text: 'Daylog JSON export');
        if (mounted) {
          _showMessage(context.l10n.t('backup_export_ok'));
        }
      }
    } catch (error) {
      if (mounted) {
        _showMessage(context.l10n.tf('backup_export_failed', {'error': error}));
      }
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
      if (mounted) {
        _showMessage(context.l10n.tf('backup_export_failed', {'error': error}));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importJson() async {
    setState(() => _busy = true);
    try {
      final picked = await FilePicker.platform.pickFiles(
        dialogTitle: context.l10n.t('settings_import_json'),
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

      final l10n = context.l10n;
      final mode = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.t('backup_import_title')),
          content: Text(
            l10n.tf('backup_import_body', {
              'entries': l10n.entriesCount(parsed.records.length),
              'habits': l10n.habitsCount(parsed.habits.length),
            }),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.t('common_cancel')),
            ),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop('replace'),
              child: Text(l10n.t('backup_replace_all')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop('merge'),
              child: Text(l10n.t('backup_merge')),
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
      if (mounted) {
        _showMessage(
          context.l10n.tf('backup_imported_msg', {
            'entries': context.l10n.entriesCount(parsed.records.length),
          }),
        );
      }
    } catch (error) {
      if (mounted) {
        _showMessage(context.l10n.tf('backup_import_failed', {'error': error}));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _backupSqlite() async {
    final dialogTitle = context.l10n.t('settings_backup_sqlite');
    setState(() => _busy = true);
    try {
      final service = ref.read(backupServiceProvider);
      final backupFile = await service.createTemporarySqliteBackup();
      final bytes = await backupFile.readAsBytes();
      final fileName = p.basename(backupFile.path);

      if (Platform.isAndroid || Platform.isIOS) {
        final savedPath = await FilePicker.platform.saveFile(
          dialogTitle: dialogTitle,
          fileName: fileName,
          type: FileType.any,
          bytes: bytes,
        );
        if (!mounted) return;
        if (savedPath != null) {
          _showMessage(context.l10n.t('backup_sqlite_saved'));
        } else {
          _showMessage(context.l10n.t('backup_cancelled'));
        }
      } else {
        await Share.shareXFiles(
          [XFile(backupFile.path)],
          subject: 'Daylog SQLite backup',
        );
        if (mounted) _showMessage(context.l10n.t('backup_sqlite_saved'));
      }
    } catch (error) {
      if (mounted) {
        _showMessage(context.l10n.tf('backup_sqlite_failed', {'error': error}));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreSqlite() async {
    setState(() => _busy = true);
    try {
      final picked = await FilePicker.platform.pickFiles(
        dialogTitle: context.l10n.t('settings_restore_sqlite'),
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

      final l10n = context.l10n;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.t('backup_restore_title')),
          content: Text(l10n.t('backup_restore_body')),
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
              child: Text(l10n.t('backup_restore_action')),
            ),
          ],
        ),
      );
      if (confirmed != true) return;

      setState(() => _busy = true);
      await service.restoreSqliteBackup(candidate);
      // Increment database epoch so Riverpod reopens the restored database.
      ref.read(databaseEpochProvider.notifier).state++;
      ref.invalidate(databaseStatsProvider);
      if (mounted) _showMessage(context.l10n.t('backup_restore_ok'));
    } catch (error) {
      if (mounted) {
        _showMessage(
          context.l10n.tf('backup_restore_failed', {'error': error}),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleAppLock(bool enable) async {
    final l10n = context.l10n;
    final lockNotifier = ref.read(appLockProvider.notifier);
    final currentPinLength = ref.read(appLockProvider).pinLength;

    if (enable) {
      final newPin = await PinSetupSheet.showCreate(context);
      if (newPin == null) return;
      await lockNotifier.enableWithPin(newPin);
      if (mounted) _showMessage(l10n.t('lock_enabled_msg'));
    } else {
      final verified = await PinSetupSheet.showVerify(
        context,
        verify: lockNotifier.verifyPin,
        pinLength: currentPinLength,
      );
      if (!verified) return;
      await lockNotifier.disableLock();
      if (mounted) _showMessage(l10n.t('lock_disabled_msg'));
    }
  }

  Future<void> _changePin() async {
    final l10n = context.l10n;
    final lockNotifier = ref.read(appLockProvider.notifier);
    final currentPinLength = ref.read(appLockProvider).pinLength;
    final verified = await PinSetupSheet.showVerify(
      context,
      verify: lockNotifier.verifyPin,
      pinLength: currentPinLength,
    );
    if (!verified || !mounted) return;

    final nextPin = await PinSetupSheet.showCreate(
      context,
      initialPinLength: currentPinLength,
    );
    if (nextPin == null) return;
    await lockNotifier.changePin(nextPin);
    if (mounted) _showMessage(l10n.t('lock_pin_changed_msg'));
  }

  Future<void> _pinHomeWidget([
    DaylogWidgetType type = DaylogWidgetType.summary,
  ]) async {
    final l10n = context.l10n;
    final service = ref.read(homeWidgetServiceProvider);
    final pinned = await service.requestPinWidget(type);
    if (!mounted) return;
    _showMessage(
      pinned
          ? l10n.t('settings_widget_pinned_msg')
          : l10n.t('settings_widget_manual_hint'),
    );
  }

  Future<void> _addQuickSettingsTile(DaylogQuickTileType type) async {
    final l10n = context.l10n;
    final service = ref.read(homeWidgetServiceProvider);
    final added = await service.requestAddQuickTile(type);
    if (!mounted) return;
    _showMessage(
      added
          ? l10n.t('settings_qs_added_msg')
          : l10n.t('settings_qs_manual_hint'),
    );
  }

  String _formatWeightGoalSubtitle(
    UserPreferences prefs,
    AppLocalizations l10n,
  ) {
    if (!prefs.weightGoalEnabled) {
      return l10n.t('weight_goal_settings_off');
    }
    final targetPart = prefs.weightGoalType == WeightGoalType.bmi
        ? (prefs.targetBmi != null
            ? 'BMI ${prefs.targetBmi!.toStringAsFixed(1)}'
            : l10n.t('weight_goal_settings_off'))
        : (prefs.targetWeightKg != null
            ? UnitConverter.formatWeight(
                prefs.targetWeightKg!,
                prefs.weightUnit,
              )
            : l10n.t('weight_goal_settings_off'));
    if (!prefs.weightGoalNotifyEnabled) {
      return targetPart;
    }
    final timeStr = formatWeightGoalTime(
      prefs.weightGoalNotifyHour,
      prefs.weightGoalNotifyMinute,
    );
    return '$targetPart · ${l10n.tf('weight_goal_notify_badge', {
          'time': timeStr
        })}';
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(userPreferencesProvider);
    final prefsNotifier = ref.read(userPreferencesProvider.notifier);
    final lockState = ref.watch(appLockProvider);
    final biometricAvailableAsync = ref.watch(biometricAvailableProvider);
    final statsAsync = ref.watch(databaseStatsProvider);
    final versionInfo =
        ref.watch(appVersionProvider).valueOrNull ?? AppVersionInfo.fallback;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('settings_title')),
      ),
      body: Stack(
        children: [
          ListTileTheme(
            data: const ListTileThemeData(
              contentPadding: EdgeInsets.symmetric(horizontal: 2, vertical: 2),
            ),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 36),
              children: [
                InkWell(
                  onTap: () => context.push('/settings/about'),
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        const DaylogLogo(size: 40, useThemeColors: true),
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
                                      color: scheme.onSurface,
                                      fontWeight: FontWeight.w800,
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
                                      'v${versionInfo.displayVersion}',
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: scheme.onSecondaryContainer,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              statsAsync.when(
                                loading: () => Text(
                                  l10n.t('settings_offline_banner'),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                error: (_, __) => Text(
                                  l10n.t('settings_offline_banner'),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                data: (stats) => Text(
                                  l10n.tf('settings_stats_banner', {
                                    'entries':
                                        l10n.entriesCount(stats.entryCount),
                                    'size': stats.formattedSize,
                                  }),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
                const FlatSectionDivider(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _SettingsJumpChip(
                      icon: Icons.straighten_rounded,
                      label: l10n.t('settings_section_units'),
                      onTap: () => _jumpTo(_unitsKey),
                    ),
                    _SettingsJumpChip(
                      icon: Icons.book_outlined,
                      label: l10n.t('settings_section_journal'),
                      onTap: () => _jumpTo(_journalKey),
                    ),
                    _SettingsJumpChip(
                      icon: Icons.lock_outline_rounded,
                      label: l10n.t('settings_section_security'),
                      onTap: () => _jumpTo(_securityKey),
                    ),
                    _SettingsJumpChip(
                      icon: Icons.widgets_outlined,
                      label: l10n.t('settings_section_widget'),
                      onTap: () => _jumpTo(_widgetKey),
                    ),
                    _SettingsJumpChip(
                      icon: Icons.backup_outlined,
                      label: l10n.t('settings_section_backup'),
                      onTap: () => _jumpTo(_backupKey),
                    ),
                  ],
                ),
                SectionHeader(
                  title: l10n.t('settings_section_appearance'),
                  padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                ),
                ExpressiveGroup(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const ExpressiveIconBadge(
                                icon: Icons.translate_rounded,
                                size: 34,
                                iconSize: 18,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  l10n.t('settings_language'),
                                  style: theme.textTheme.titleSmall
                                      ?.copyWith(color: scheme.onSurface),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<AppLanguage>(
                              showSelectedIcon: false,
                              segments: [
                                for (final lang in AppLanguage.values)
                                  ButtonSegment(
                                    value: lang,
                                    label: Text(lang.nativeName),
                                  ),
                              ],
                              selected: {prefs.language},
                              onSelectionChanged: (s) =>
                                  prefsNotifier.setLanguage(s.first),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const ExpressiveIconBadge(
                                icon: Icons.contrast_rounded,
                                size: 34,
                                iconSize: 18,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  l10n.t('settings_theme'),
                                  style: theme.textTheme.titleSmall
                                      ?.copyWith(color: scheme.onSurface),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<ThemeMode>(
                              showSelectedIcon: false,
                              segments: [
                                ButtonSegment(
                                  value: ThemeMode.system,
                                  icon: const Icon(
                                      Icons.brightness_auto_rounded,
                                      size: 18),
                                  label: Text(l10n.t('theme_system')),
                                ),
                                ButtonSegment(
                                  value: ThemeMode.light,
                                  icon: const Icon(Icons.light_mode_outlined,
                                      size: 18),
                                  label: Text(l10n.t('theme_light')),
                                ),
                                ButtonSegment(
                                  value: ThemeMode.dark,
                                  icon: const Icon(Icons.dark_mode_outlined,
                                      size: 18),
                                  label: Text(l10n.t('theme_dark')),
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
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const ExpressiveIconBadge(
                                icon: Icons.palette_rounded,
                                size: 34,
                                iconSize: 18,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.t('settings_color_palette'),
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(color: scheme.onSurface),
                                    ),
                                    Text(
                                      prefs.useDynamicColor
                                          ? l10n.t(
                                              'settings_color_palette_monet_hint',
                                            )
                                          : l10n
                                              .t('settings_color_palette_sub'),
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ThemePalettePicker(
                            selectedTheme: prefs.colorTheme,
                            isDynamicColorActive: prefs.useDynamicColor,
                            onSelectTheme: prefsNotifier.selectColorTheme,
                          ),
                        ],
                      ),
                    ),
                    SwitchListTile(
                      secondary: const ExpressiveIconBadge(
                        icon: Icons.auto_awesome_rounded,
                      ),
                      title: Text(l10n.t('settings_dynamic_color')),
                      subtitle: Text(l10n.t('settings_dynamic_color_sub')),
                      value: prefs.useDynamicColor,
                      onChanged: prefsNotifier.setUseDynamicColor,
                    ),
                    SwitchListTile(
                      secondary: const ExpressiveIconBadge(
                        icon: Icons.dark_mode_rounded,
                      ),
                      title: Text(l10n.t('settings_amoled_dark')),
                      subtitle: Text(l10n.t('settings_amoled_dark_sub')),
                      value: prefs.amoledDark,
                      onChanged: prefsNotifier.setAmoledDark,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const ExpressiveIconBadge(
                                icon: Icons.rounded_corner_rounded,
                                size: 34,
                                iconSize: 18,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.t('appearance_corner_style'),
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(color: scheme.onSurface),
                                    ),
                                    Text(
                                      l10n.t('appearance_corner_style_sub'),
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<AppCornerStyle>(
                              showSelectedIcon: false,
                              segments: [
                                for (final style in AppCornerStyle.values)
                                  ButtonSegment(
                                    value: style,
                                    label: Text(l10n.cornerStyleLabel(style)),
                                  ),
                              ],
                              selected: {prefs.cornerStyle},
                              onSelectionChanged: (s) =>
                                  prefsNotifier.setCornerStyle(s.first),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const ExpressiveIconBadge(
                                icon: Icons.format_size_rounded,
                                size: 34,
                                iconSize: 18,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.t('appearance_text_size'),
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(color: scheme.onSurface),
                                    ),
                                    Text(
                                      l10n.t('appearance_text_size_sub'),
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<AppTextScale>(
                              showSelectedIcon: false,
                              segments: [
                                for (final scale in AppTextScale.values)
                                  ButtonSegment(
                                    value: scale,
                                    label: Text(l10n.textScaleLabel(scale)),
                                  ),
                              ],
                              selected: {prefs.textScale},
                              onSelectionChanged: (s) =>
                                  prefsNotifier.setTextScale(s.first),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const ExpressiveIconBadge(
                                icon: Icons.view_agenda_outlined,
                                size: 34,
                                iconSize: 18,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.t('appearance_density'),
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(color: scheme.onSurface),
                                    ),
                                    Text(
                                      l10n.t('appearance_density_sub'),
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<AppLayoutDensity>(
                              showSelectedIcon: false,
                              segments: [
                                for (final density in AppLayoutDensity.values)
                                  ButtonSegment(
                                    value: density,
                                    label:
                                        Text(l10n.layoutDensityLabel(density)),
                                  ),
                              ],
                              selected: {prefs.layoutDensity},
                              onSelectionChanged: (s) =>
                                  prefsNotifier.setLayoutDensity(s.first),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SwitchListTile(
                      secondary: const ExpressiveIconBadge(
                        icon: Icons.border_style_rounded,
                      ),
                      title: Text(l10n.t('appearance_high_contrast')),
                      subtitle: Text(l10n.t('appearance_high_contrast_sub')),
                      value: prefs.highContrastBorders,
                      onChanged: prefsNotifier.setHighContrastBorders,
                    ),
                  ],
                ),
                SectionHeader(
                  key: _unitsKey,
                  title: l10n.t('settings_section_units'),
                ),
                ExpressiveGroup(
                  children: [
                    _UnitPreferenceTile<WeightUnit>(
                      icon: Icons.monitor_weight_outlined,
                      badgeColors: SectionColors.body(theme.brightness),
                      title: l10n.t('unit_weight'),
                      value: prefs.weightUnit,
                      options: const [
                        (WeightUnit.kg, 'kg'),
                        (WeightUnit.lb, 'lb'),
                      ],
                      onChanged: prefsNotifier.setWeightUnit,
                    ),
                    _UnitPreferenceTile<HeightUnit>(
                      icon: Icons.straighten_rounded,
                      badgeColors: SectionColors.sleep(theme.brightness),
                      title: l10n.t('unit_height'),
                      value: prefs.heightUnit,
                      options: const [
                        (HeightUnit.cm, 'cm'),
                        (HeightUnit.ftIn, 'ft/in'),
                      ],
                      onChanged: prefsNotifier.setHeightUnit,
                    ),
                    _UnitPreferenceTile<HydrationUnit>(
                      icon: Icons.water_drop_outlined,
                      badgeColors: SectionColors.hydration(theme.brightness),
                      title: l10n.t('unit_hydration'),
                      value: prefs.hydrationUnit,
                      options: const [
                        (HydrationUnit.ml, 'ml / L'),
                        (HydrationUnit.flOz, 'fl oz'),
                      ],
                      onChanged: prefsNotifier.setHydrationUnit,
                    ),
                  ],
                ),
                SectionHeader(
                  key: _journalKey,
                  title: l10n.t('settings_section_journal'),
                ),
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
                      title: Text(l10n.t('settings_manage_habits')),
                      subtitle: Text(l10n.t('settings_manage_habits_sub')),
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
                      title: Text(l10n.t('settings_food_db')),
                      subtitle: Text(l10n.t('settings_food_db_sub')),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => FoodCatalogSheet.show(context),
                    ),
                    ListTile(
                      leading: ExpressiveIconBadge(
                        icon: Icons.extension_rounded,
                        backgroundColor:
                            SectionColors.habits(theme.brightness).container,
                        foregroundColor:
                            SectionColors.habits(theme.brightness).onContainer,
                      ),
                      title: Text(l10n.t('modules_title')),
                      subtitle: Text(l10n.t('modules_settings_sub')),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/more/modules'),
                    ),
                    ListTile(
                      leading: ExpressiveIconBadge(
                        icon: Icons.track_changes_rounded,
                        backgroundColor:
                            SectionColors.hydration(theme.brightness).container,
                        foregroundColor:
                            SectionColors.hydration(theme.brightness)
                                .onContainer,
                      ),
                      title: Text(l10n.t('targets_settings_title')),
                      subtitle: Text(
                        prefs.dailyTargetsEnabled
                            ? '${UnitConverter.formatHydration(prefs.targetHydrationMl, prefs.hydrationUnit)} · ${UnitConverter.formatSleepDuration(prefs.targetSleepMinutes)} · ${UnitConverter.formatActivityDuration(prefs.targetActivityMinutes)}'
                            : l10n.t('targets_settings_off'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => DailyTargetsSheet.show(context),
                    ),
                    ListTile(
                      leading: ExpressiveIconBadge(
                        icon: Icons.flag_outlined,
                        backgroundColor:
                            SectionColors.body(theme.brightness).container,
                        foregroundColor:
                            SectionColors.body(theme.brightness).onContainer,
                      ),
                      title: Text(l10n.t('weight_goal_settings_title')),
                      subtitle: Text(
                        _formatWeightGoalSubtitle(prefs, l10n),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => WeightGoalSheet.show(context),
                    ),
                    ListTile(
                      leading: ExpressiveIconBadge(
                        icon: Icons.dashboard_customize_rounded,
                        backgroundColor: scheme.primaryContainer,
                        foregroundColor: scheme.onPrimaryContainer,
                      ),
                      title: Text(l10n.t('dashboard_customize_title')),
                      subtitle: Text(
                        l10n.tf('dashboard_customize_settings_sub', {
                          'sections': prefs.visibleDashboardSectionCount,
                          'total': DashboardSectionId.values.length,
                          'stats': prefs.dashboardStats.length,
                        }),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => CustomizeDashboardSheet.show(context),
                    ),
                    SwitchListTile(
                      secondary: ExpressiveIconBadge(
                        icon: Icons.auto_awesome_rounded,
                        backgroundColor: scheme.primaryContainer,
                        foregroundColor: scheme.onPrimaryContainer,
                      ),
                      title: Text(l10n.t('smart_log_settings_title')),
                      subtitle: Text(l10n.t('smart_log_settings_sub')),
                      value: prefs.smartLogEnabled,
                      onChanged: prefsNotifier.setSmartLogEnabled,
                    ),
                    ListTile(
                      leading: ExpressiveIconBadge(
                        icon: Icons.person_outline_rounded,
                        backgroundColor:
                            SectionColors.mood(theme.brightness).container,
                        foregroundColor:
                            SectionColors.mood(theme.brightness).onContainer,
                      ),
                      title: Text(l10n.t('settings_profile')),
                      subtitle: Text(
                        prefs.trimmedUserName != null
                            ? '${prefs.trimmedUserName} · ${l10n.genderLabel(prefs.gender)}'
                            : l10n.genderLabel(prefs.gender),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _ProfileEditorSheet.show(context),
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
                                      l10n.t('ideas_title'),
                                      style: theme.textTheme.bodyLarge,
                                    ),
                                    Text(
                                      l10n.suggestionModeDescription(
                                        prefs.suggestionMode,
                                      ),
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
                              segments: [
                                ButtonSegment(
                                  value: ActivitySuggestionMode.balance,
                                  label: Text(l10n.suggestionModeLabel(
                                      ActivitySuggestionMode.balance)),
                                ),
                                ButtonSegment(
                                  value: ActivitySuggestionMode.extra,
                                  label: Text(l10n.suggestionModeLabel(
                                      ActivitySuggestionMode.extra)),
                                ),
                                ButtonSegment(
                                  value: ActivitySuggestionMode.off,
                                  label: Text(l10n.suggestionModeLabel(
                                      ActivitySuggestionMode.off)),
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
                              l10n.t('mode_extra_margin_label'),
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
                                      color: prefs.extraActivityMarginKcal ==
                                              margin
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
                    SwitchListTile(
                      secondary: ExpressiveIconBadge(
                        icon: Icons.monitor_weight_outlined,
                        backgroundColor:
                            SectionColors.body(theme.brightness).container,
                        foregroundColor:
                            SectionColors.body(theme.brightness).onContainer,
                      ),
                      title: Text(l10n.t('settings_weight_estimates')),
                      subtitle: Text(l10n.t('settings_weight_estimates_sub')),
                      value: prefs.useWeightForEstimates,
                      onChanged: prefsNotifier.setUseWeightForEstimates,
                    ),
                  ],
                ),
                SectionHeader(
                  key: _securityKey,
                  title: l10n.t('settings_section_security'),
                  subtitle: l10n.t('settings_section_security_sub'),
                ),
                ExpressiveGroup(
                  children: [
                    SwitchListTile(
                      secondary: const ExpressiveIconBadge(
                        icon: Icons.lock_outline_rounded,
                      ),
                      title: Text(l10n.t('settings_app_lock')),
                      subtitle: Text(l10n.t('settings_app_lock_sub')),
                      value: lockState.isEnabled,
                      onChanged: _toggleAppLock,
                    ),
                    if (lockState.isEnabled) ...[
                      SwitchListTile(
                        secondary: const ExpressiveIconBadge(
                          icon: Icons.fingerprint_rounded,
                        ),
                        title: Text(l10n.t('settings_biometric_lock')),
                        subtitle: Text(
                          biometricAvailableAsync.valueOrNull == true
                              ? l10n.t('settings_biometric_lock_sub')
                              : l10n.t('settings_biometric_unavailable'),
                        ),
                        value: lockState.biometricEnabled,
                        onChanged: biometricAvailableAsync.valueOrNull == true
                            ? (v) => ref
                                .read(appLockProvider.notifier)
                                .setBiometricEnabled(v)
                            : null,
                      ),
                      ListTile(
                        leading: const ExpressiveIconBadge(
                          icon: Icons.pin_outlined,
                        ),
                        title: Text(l10n.t('settings_change_pin')),
                        subtitle: Text(l10n.t('settings_change_pin_sub')),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: _changePin,
                      ),
                    ],
                    ListTile(
                      leading: const ExpressiveIconBadge(
                        icon: Icons.info_outline_rounded,
                      ),
                      title: Text(l10n.t('settings_app_lock_scope_title')),
                      subtitle: Text(l10n.t('settings_app_lock_scope_sub')),
                    ),
                  ],
                ),
                SectionHeader(
                  key: _widgetKey,
                  title: l10n.t('settings_section_widget'),
                  subtitle: l10n.t('settings_section_widget_sub'),
                ),
                ExpressiveGroup(
                  children: [
                    ListTile(
                      leading: const ExpressiveIconBadge(
                        icon: Icons.widgets_outlined,
                      ),
                      title: Text(l10n.t('settings_widget_pin')),
                      subtitle: Text(l10n.t('settings_widget_pin_sub')),
                      trailing: const Icon(Icons.add_circle_outline_rounded),
                      onTap: () => _pinHomeWidget(DaylogWidgetType.summary),
                    ),
                    ListTile(
                      leading: ExpressiveIconBadge(
                        icon: Icons.water_drop_rounded,
                        backgroundColor:
                            SectionColors.hydration(theme.brightness).container,
                        foregroundColor:
                            SectionColors.hydration(theme.brightness)
                                .onContainer,
                      ),
                      title: Text(l10n.t('settings_widget_water_title')),
                      subtitle: Text(l10n.t('settings_widget_water_sub')),
                      trailing: const Icon(Icons.add_circle_outline_rounded),
                      onTap: () => _pinHomeWidget(DaylogWidgetType.water),
                    ),
                    ListTile(
                      leading: ExpressiveIconBadge(
                        icon: Icons.mood_rounded,
                        backgroundColor:
                            SectionColors.mood(theme.brightness).container,
                        foregroundColor:
                            SectionColors.mood(theme.brightness).onContainer,
                      ),
                      title: Text(l10n.t('settings_widget_mood_title')),
                      subtitle: Text(l10n.t('settings_widget_mood_sub')),
                      trailing: const Icon(Icons.add_circle_outline_rounded),
                      onTap: () => _pinHomeWidget(DaylogWidgetType.mood),
                    ),
                    ListTile(
                      leading: ExpressiveIconBadge(
                        icon: Icons.bolt_rounded,
                        backgroundColor:
                            SectionColors.activity(theme.brightness).container,
                        foregroundColor:
                            SectionColors.activity(theme.brightness)
                                .onContainer,
                      ),
                      title: Text(l10n.t('settings_widget_energy_title')),
                      subtitle: Text(l10n.t('settings_widget_energy_sub')),
                      trailing: const Icon(Icons.add_circle_outline_rounded),
                      onTap: () => _pinHomeWidget(DaylogWidgetType.energy),
                    ),
                    SwitchListTile(
                      secondary: const ExpressiveIconBadge(
                        icon: Icons.visibility_off_outlined,
                      ),
                      title: Text(l10n.t('settings_widget_hide_details')),
                      subtitle:
                          Text(l10n.t('settings_widget_hide_details_sub')),
                      value: prefs.hideWidgetDetailsWhenLocked,
                      onChanged: prefsNotifier.setHideWidgetDetailsWhenLocked,
                    ),
                  ],
                ),
                SectionHeader(
                  title: l10n.t('settings_section_qs'),
                  subtitle: l10n.t('settings_section_qs_sub'),
                ),
                ExpressiveGroup(
                  children: [
                    ListTile(
                      leading: ExpressiveIconBadge(
                        icon: Icons.water_drop_rounded,
                        backgroundColor:
                            SectionColors.hydration(theme.brightness).container,
                        foregroundColor:
                            SectionColors.hydration(theme.brightness)
                                .onContainer,
                      ),
                      title: Text(l10n.t('settings_qs_add_water')),
                      subtitle: Text(l10n.t('settings_qs_add_water_sub')),
                      trailing: const Icon(Icons.add_circle_outline_rounded),
                      onTap: () => _addQuickSettingsTile(
                        DaylogQuickTileType.addWater,
                      ),
                    ),
                    ListTile(
                      leading: ExpressiveIconBadge(
                        icon: Icons.remove_circle_outline_rounded,
                        backgroundColor:
                            SectionColors.hydration(theme.brightness).container,
                        foregroundColor:
                            SectionColors.hydration(theme.brightness)
                                .onContainer,
                      ),
                      title: Text(l10n.t('settings_qs_less_water')),
                      subtitle: Text(l10n.t('settings_qs_less_water_sub')),
                      trailing: const Icon(Icons.add_circle_outline_rounded),
                      onTap: () => _addQuickSettingsTile(
                        DaylogQuickTileType.lessWater,
                      ),
                    ),
                    ListTile(
                      leading: ExpressiveIconBadge(
                        icon: Icons.bedtime_rounded,
                        backgroundColor:
                            SectionColors.sleep(theme.brightness).container,
                        foregroundColor:
                            SectionColors.sleep(theme.brightness).onContainer,
                      ),
                      title: Text(l10n.t('settings_qs_add_sleep')),
                      subtitle: Text(l10n.t('settings_qs_add_sleep_sub')),
                      trailing: const Icon(Icons.add_circle_outline_rounded),
                      onTap: () => _addQuickSettingsTile(
                        DaylogQuickTileType.addSleep,
                      ),
                    ),
                    ListTile(
                      leading: const ExpressiveIconBadge(
                        icon: Icons.add_box_outlined,
                      ),
                      title: Text(l10n.t('settings_qs_quick_log')),
                      subtitle: Text(l10n.t('settings_qs_quick_log_sub')),
                      trailing: const Icon(Icons.add_circle_outline_rounded),
                      onTap: () => _addQuickSettingsTile(
                        DaylogQuickTileType.quickLog,
                      ),
                    ),
                    ListTile(
                      leading: ExpressiveIconBadge(
                        icon: Icons.directions_walk_rounded,
                        backgroundColor:
                            SectionColors.activity(theme.brightness).container,
                        foregroundColor:
                            SectionColors.activity(theme.brightness)
                                .onContainer,
                      ),
                      title: Text(l10n.t('settings_qs_steps')),
                      subtitle: Text(l10n.t('settings_qs_steps_sub')),
                      trailing: const Icon(Icons.add_circle_outline_rounded),
                      onTap: () => _addQuickSettingsTile(
                        DaylogQuickTileType.steps,
                      ),
                    ),
                  ],
                ),
                SectionHeader(
                  key: _backupKey,
                  title: l10n.t('settings_section_backup'),
                  subtitle: l10n.t('settings_section_backup_sub'),
                ),
                ExpressiveGroup(
                  children: [
                    ListTile(
                      leading: const ExpressiveIconBadge(
                        icon: Icons.enhanced_encryption_rounded,
                      ),
                      title: Text(l10n.t('settings_export_encrypted')),
                      subtitle: Text(l10n.t('settings_export_encrypted_sub')),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _busy ? null : _exportEncryptedBackup,
                    ),
                    ListTile(
                      leading: const ExpressiveIconBadge(
                        icon: Icons.lock_open_rounded,
                      ),
                      title: Text(l10n.t('settings_import_encrypted')),
                      subtitle: Text(l10n.t('settings_import_encrypted_sub')),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _busy ? null : _importEncryptedBackup,
                    ),
                    ListTile(
                      leading: const ExpressiveIconBadge(
                        icon: Icons.file_upload_outlined,
                      ),
                      title: Text(l10n.t('settings_export_json')),
                      subtitle: Text(l10n.t('settings_export_json_sub')),
                      trailing: IconButton(
                        tooltip: l10n.t('settings_share_json'),
                        onPressed: _busy ? null : _shareJsonExport,
                        icon: const Icon(Icons.share_outlined),
                      ),
                      onTap: _busy ? null : _exportJson,
                    ),
                    ListTile(
                      leading: const ExpressiveIconBadge(
                        icon: Icons.file_download_outlined,
                      ),
                      title: Text(l10n.t('settings_import_json')),
                      subtitle: Text(l10n.t('settings_import_json_sub')),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _busy ? null : _importJson,
                    ),
                    ListTile(
                      leading: const ExpressiveIconBadge(
                        icon: Icons.storage_rounded,
                      ),
                      title: Text(l10n.t('settings_backup_sqlite')),
                      subtitle: Text(l10n.t('settings_backup_sqlite_sub')),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _busy ? null : _backupSqlite,
                    ),
                    ListTile(
                      leading: const ExpressiveIconBadge(
                        icon: Icons.restore_rounded,
                      ),
                      title: Text(l10n.t('settings_restore_sqlite')),
                      subtitle: Text(l10n.t('settings_restore_sqlite_sub')),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _busy ? null : _restoreSqlite,
                    ),
                  ],
                ),
                SectionHeader(title: l10n.t('settings_section_privacy_info')),
                ExpressiveGroup(
                  children: [
                    ListTile(
                      leading: const ExpressiveIconBadge(
                        icon: Icons.auto_awesome_outlined,
                      ),
                      title: Text(l10n.t('settings_setup_guide')),
                      subtitle: Text(l10n.t('settings_setup_guide_sub')),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/setup?replay=true'),
                    ),
                    ListTile(
                      leading: const ExpressiveIconBadge(
                        icon: Icons.shield_outlined,
                      ),
                      title: Text(l10n.t('settings_privacy_info')),
                      subtitle: Text(l10n.t('settings_privacy_info_sub')),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/settings/privacy'),
                    ),
                    ListTile(
                      leading:
                          const DaylogLogo(size: 36, useThemeColors: false),
                      title: Text(l10n.t('settings_about')),
                      subtitle: statsAsync.when(
                        loading: () => Text(
                          l10n.tf('settings_about_sub_fallback', {
                            'version': versionInfo.displayVersion,
                          }),
                        ),
                        error: (_, __) => Text(
                          l10n.tf('settings_about_sub_fallback', {
                            'version': versionInfo.displayVersion,
                          }),
                        ),
                        data: (stats) => Text(
                          l10n.tf('settings_about_sub_stats', {
                            'version': versionInfo.displayVersion,
                            'entries': l10n.entriesCount(stats.entryCount),
                            'size': stats.formattedSize,
                          }),
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/settings/about'),
                    ),
                  ],
                ),
              ],
            ),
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

class _SettingsJumpChip extends StatelessWidget {
  const _SettingsJumpChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: scheme.primary),
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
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
    this.badgeColors,
  });

  final IconData icon;
  final String title;
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;
  final CategoryTone? badgeColors;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
      child: Row(
        children: [
          ExpressiveIconBadge(
            icon: icon,
            backgroundColor: badgeColors?.container,
            foregroundColor: badgeColors?.onContainer,
          ),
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

class _ProfileEditorSheet extends ConsumerStatefulWidget {
  const _ProfileEditorSheet();

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => const _ProfileEditorSheet(),
    );
  }

  @override
  ConsumerState<_ProfileEditorSheet> createState() =>
      _ProfileEditorSheetState();
}

class _ProfileEditorSheetState extends ConsumerState<_ProfileEditorSheet> {
  late final TextEditingController _nameController;
  late UserGender _gender;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(userPreferencesProvider);
    _nameController = TextEditingController(text: prefs.trimmedUserName ?? '');
    _gender = prefs.gender;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final notifier = ref.read(userPreferencesProvider.notifier);
    await notifier.setUserName(_nameController.text);
    await notifier.setGender(_gender);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.t('settings_profile'),
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.t('setup_profile_sub'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            maxLength: 40,
            decoration: InputDecoration(
              labelText: l10n.t('profile_name_label'),
              hintText: l10n.t('profile_name_hint'),
              counterText: '',
              prefixIcon: const Icon(Icons.person_outline_rounded),
              filled: true,
              fillColor: scheme.surfaceContainerLow,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            l10n.t('profile_gender_label'),
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final g in UserGender.values)
                ChoiceChip(
                  label: Text(l10n.genderLabel(g)),
                  selected: _gender == g,
                  showCheckmark: false,
                  selectedColor: scheme.primaryContainer,
                  backgroundColor: scheme.surfaceContainerLow,
                  onSelected: (_) => setState(() => _gender = g),
                ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _save,
            child: Text(l10n.t('common_save')),
          ),
        ],
      ),
    );
  }
}
