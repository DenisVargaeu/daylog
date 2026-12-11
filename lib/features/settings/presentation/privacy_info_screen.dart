import 'package:flutter/material.dart';

import '../../../shared/widgets/expressive_section.dart';

/// Transparent local-first privacy overview screen.
class PrivacyInfoScreen extends StatelessWidget {
  const PrivacyInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Privacy & data')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          ExpressiveSurface(
            color: scheme.primaryContainer,
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.shield_outlined,
                  size: 32,
                  color: scheme.onPrimaryContainer,
                ),
                const SizedBox(height: 12),
                Text(
                  'Your journal stays on your device',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Daylog is built offline-first. Every entry, note, habit, and measurement is stored in a local SQLite database inside this app\'s private storage.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onPrimaryContainer.withValues(alpha: 0.88),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const ExpressiveGroup(
            children: [
              _PrivacyRow(
                icon: Icons.cloud_off_rounded,
                title: 'No cloud sync or accounts',
                body:
                    'You never need to sign up, log in, or connect to the internet to use any part of Daylog.',
              ),
              _PrivacyRow(
                icon: Icons.visibility_off_outlined,
                title: 'Zero telemetry or tracking',
                body:
                    'Daylog does not include third-party analytics SDKs, crash reporters, ad networks, or behavioral profiling.',
              ),
              _PrivacyRow(
                icon: Icons.file_download_outlined,
                title: 'Full data portability',
                body:
                    'Export your journal at any time as standard human-readable JSON or a complete SQLite database backup, and restore it whenever you choose.',
              ),
              _PrivacyRow(
                icon: Icons.favorite_outline_rounded,
                title: 'Neutral personal record',
                body:
                    'Daylog avoids ideal-weight targets, calorie restriction prompts, or body comparisons. Every field is optional.',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PrivacyRow extends StatelessWidget {
  const _PrivacyRow({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 20, color: scheme.onSecondaryContainer),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(color: scheme.onSurface)),
                const SizedBox(height: 4),
                Text(body, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
