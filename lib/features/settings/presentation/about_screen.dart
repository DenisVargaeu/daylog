import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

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
            context, _websiteUri.toString(), 'Copied https://denisvarga.eu');
      }
    } catch (_) {
      if (context.mounted) {
        _copyText(
            context, _websiteUri.toString(), 'Copied https://denisvarga.eu');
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

    return Scaffold(
      appBar: AppBar(title: const Text('About')),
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
                    'Version ${versionInfo.displayVersion}',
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
                    'A calm, privacy-first daily health and lifestyle journal built offline-first for Android.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          const SectionHeader(title: 'Creator'),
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
                title: const Text('Made by Denis Varga'),
                subtitle: const Text('Design & development'),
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
                subtitle: const Text('Visit website'),
                trailing: IconButton(
                  tooltip: 'Copy link',
                  onPressed: () => _copyText(
                    context,
                    _websiteUri.toString(),
                    'Copied https://denisvarga.eu',
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 20),
                ),
                onTap: () => _openWebsite(context),
              ),
            ],
          ),
          const SectionHeader(title: 'Version & diagnostics'),
          ExpressiveGroup(
            children: [
              ListTile(
                leading: const Icon(Icons.tag_rounded),
                title: const Text('App version'),
                subtitle: Text(
                  'v${versionInfo.fullVersion} · DB schema v${versionInfo.databaseSchemaVersion} · Export v${versionInfo.exportFormatVersion}',
                  style: AppTypography.tabular(theme.textTheme.bodySmall),
                ),
                trailing: IconButton(
                  tooltip: 'Copy version info',
                  onPressed: () => _copyText(
                    context,
                    versionInfo.diagnosticSummary,
                    'Copied version info',
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 20),
                ),
                onTap: () => _copyText(
                  context,
                  versionInfo.diagnosticSummary,
                  'Copied version info',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.storage_rounded),
                title: const Text('Local database'),
                subtitle: statsAsync.when(
                  loading: () => const Text('Checking local SQLite storage...'),
                  error: (_, __) => const Text('SQLite stored on device'),
                  data: (stats) => Text(
                    '${stats.entryCount} ${stats.entryCount == 1 ? 'entry' : 'entries'} · ${stats.habitCount} ${stats.habitCount == 1 ? 'habit' : 'habits'} · ${stats.formattedSize}',
                  ),
                ),
              ),
              const ListTile(
                leading: Icon(Icons.offline_pin_outlined),
                title: Text('Offline-first design'),
                subtitle: Text(
                  'SQLite via Drift · Material 3 Expressive · Android Monet',
                ),
              ),
            ],
          ),
          const SectionHeader(title: 'Legal & privacy'),
          ExpressiveGroup(
            children: [
              ListTile(
                leading: const Icon(Icons.shield_outlined),
                title: const Text('Privacy information'),
                subtitle:
                    const Text('No accounts, no cloud sync, zero tracking'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/settings/privacy'),
              ),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Open-source licenses'),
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
