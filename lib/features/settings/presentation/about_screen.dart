import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/version/app_version.dart';
import '../../../shared/widgets/daylog_logo.dart';
import '../../../shared/widgets/expressive_section.dart';
import 'settings_screen.dart';

/// Dedicated About screen with dynamic version info, creator attribution,
/// local storage stats, and legal notices.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  static final Uri _websiteUri = Uri.parse('https://denisvarga.eu');
  static const String _websiteDisplay = 'denisvarga.eu';

  Future<void> _openWebsite(BuildContext context) async {
    try {
      final launched = await launchUrl(
        _websiteUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        _copyText(
          context,
          _websiteUri.toString(),
          context.l10n.t('about_copied_url'),
        );
      }
    } catch (_) {
      if (context.mounted) {
        _copyText(
          context,
          _websiteUri.toString(),
          context.l10n.t('about_copied_url'),
        );
      }
    }
  }

  Future<void> _copyText(
    BuildContext context,
    String text,
    String message,
  ) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(databaseStatsProvider);
    final versionInfo =
        ref.watch(appVersionProvider).valueOrNull ?? AppVersionInfo.fallback;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('about_title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          ExpressiveSurface(
            radius: AppShapes.heroRadius,
            color: scheme.surfaceContainerHigh,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: Column(
              children: [
                const DaylogLogo(size: 84, useThemeColors: false),
                const SizedBox(height: 16),
                Text('Daylog', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    l10n.tf('about_version_pill', {
                      'version': versionInfo.displayVersion,
                    }),
                    style: AppTypography.tabular(
                      theme.textTheme.labelLarge?.copyWith(
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: Text(
                    l10n.t('about_tagline'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          SectionHeader(title: l10n.t('about_section_creator')),
          ExpressiveGroup(
            children: [
              ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.person_outline_rounded,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                title: Text(l10n.t('about_made_by')),
                subtitle: Text(l10n.t('about_design_dev')),
              ),
              ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.language_rounded,
                    color: scheme.onSecondaryContainer,
                  ),
                ),
                title: const Text(_websiteDisplay),
                subtitle: Text(l10n.t('about_visit_website')),
                trailing: IconButton(
                  tooltip: l10n.t('about_copy_link'),
                  onPressed: () => _copyText(
                    context,
                    _websiteUri.toString(),
                    l10n.t('about_copied_url'),
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 20),
                ),
                onTap: () => _openWebsite(context),
              ),
            ],
          ),
          SectionHeader(title: l10n.t('about_section_version')),
          ExpressiveGroup(
            children: [
              ListTile(
                leading: const Icon(Icons.tag_rounded),
                title: Text(l10n.t('about_app_version')),
                subtitle: Text(
                  'v${versionInfo.fullVersion} · DB schema v${versionInfo.databaseSchemaVersion} · Export v${versionInfo.exportFormatVersion}',
                  style: AppTypography.tabular(theme.textTheme.bodySmall),
                ),
                trailing: IconButton(
                  tooltip: l10n.t('about_copy_version'),
                  onPressed: () => _copyText(
                    context,
                    versionInfo.diagnosticSummary,
                    l10n.t('about_copied_version'),
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 20),
                ),
                onTap: () => _copyText(
                  context,
                  versionInfo.diagnosticSummary,
                  l10n.t('about_copied_version'),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.storage_rounded),
                title: Text(l10n.t('about_local_db')),
                subtitle: statsAsync.when(
                  loading: () => Text(l10n.t('about_checking_db')),
                  error: (_, __) => Text(l10n.t('about_db_fallback')),
                  data: (stats) => Text(
                    '${l10n.entriesCount(stats.entryCount)} · ${l10n.habitsCount(stats.habitCount)} · ${stats.formattedSize}',
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.offline_pin_outlined),
                title: Text(l10n.t('about_offline_title')),
                subtitle: const Text(
                  'SQLite via Drift · Material 3 Expressive · Android Monet',
                ),
              ),
            ],
          ),
          SectionHeader(title: l10n.t('about_section_legal')),
          ExpressiveGroup(
            children: [
              ListTile(
                leading: const Icon(Icons.shield_outlined),
                title: Text(l10n.t('settings_privacy_info')),
                subtitle: Text(l10n.t('about_privacy_sub')),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/settings/privacy'),
              ),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: Text(l10n.t('about_licenses')),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: versionInfo.appName,
                  applicationVersion: versionInfo.fullVersion,
                  applicationIcon: const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: DaylogLogo(size: 56, useThemeColors: false),
                  ),
                  applicationLegalese: 'Made by Denis Varga · denisvarga.eu',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
