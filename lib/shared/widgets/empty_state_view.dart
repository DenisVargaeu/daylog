import 'package:flutter/material.dart';

import '../../core/motion/daylog_motion.dart';
import 'daylog_motion_widgets.dart';

/// Neutral, calm empty state for screens and chart sections without data yet.
class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return DaylogStaggeredReveal(
      duration: DaylogMotion.medium,
      slideY: 12.0,
      initialScale: 0.96,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 24,
          vertical: compact ? 20 : 36,
        ),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: compact ? 44 : 56,
                height: compact ? 44 : 56,
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer.withValues(alpha: 0.65),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: compact ? 22 : 26,
                  color: scheme.onSecondaryContainer,
                ),
              ),
              SizedBox(height: compact ? 10 : 14),
              Text(
                title,
                style: compact
                    ? theme.textTheme.titleMedium
                    : theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                SizedBox(height: compact ? 14 : 18),
                DaylogSpringPress(
                  onTap: onAction,
                  pressedScale: DaylogMotion.pressScaleButton,
                  enableHaptics: false,
                  child: FilledButton.tonal(
                    onPressed: onAction,
                    child: Text(actionLabel!),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
