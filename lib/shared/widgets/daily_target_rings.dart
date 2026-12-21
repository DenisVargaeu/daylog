import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/section_colors.dart';
import '../../core/utils/unit_converter.dart';
import '../models/user_preferences.dart';

/// Immutable data model for a single concentric ring metric.
@immutable
class TargetRingData {
  const TargetRingData({
    required this.label,
    required this.icon,
    required this.color,
    required this.containerColor,
    required this.onContainerColor,
    required this.currentLabel,
    required this.targetLabel,
    required this.rawProgress,
    required this.isLogged,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color containerColor;
  final Color onContainerColor;
  final String currentLabel;
  final String targetLabel;

  /// Raw ratio (`current / target`), may exceed `1.0`. `0.0` when not logged.
  final double rawProgress;

  /// Whether the underlying metric was actually logged (never invent zeroes).
  final bool isLogged;

  double get clampedProgress => rawProgress.clamp(0.0, 1.0);
  int get percent => (rawProgress * 100).round();
  bool get isReached => isLogged && rawProgress >= 1.0;
}

/// Computes the 3 standard Daylog concentric target rings (Hydration, Sleep, Activity).
List<TargetRingData> buildDailyTargetRings({
  required BuildContext context,
  required UserPreferences prefs,
  required int? hydrationMl,
  required int? sleepMinutes,
  required int? activityMinutes,
}) {
  final theme = Theme.of(context);
  final l10n = context.l10n;
  final brightness = theme.brightness;

  final hydroTone = SectionColors.hydration(brightness);
  final sleepTone = SectionColors.sleep(brightness);
  final actTone = SectionColors.activity(brightness);

  final hydroLogged = hydrationMl != null && hydrationMl > 0;
  final sleepLogged = sleepMinutes != null && sleepMinutes > 0;
  final actLogged = activityMinutes != null && activityMinutes > 0;

  final hydroRatio = (hydroLogged && prefs.targetHydrationMl > 0)
      ? hydrationMl / prefs.targetHydrationMl
      : 0.0;
  final sleepRatio = (sleepLogged && prefs.targetSleepMinutes > 0)
      ? sleepMinutes / prefs.targetSleepMinutes
      : 0.0;
  final actRatio = (actLogged && prefs.targetActivityMinutes > 0)
      ? activityMinutes / prefs.targetActivityMinutes
      : 0.0;

  return [
    TargetRingData(
      label: l10n.t('home_bento_water'),
      icon: Icons.water_drop_rounded,
      color: hydroTone.accent,
      containerColor: hydroTone.container,
      onContainerColor: hydroTone.onContainer,
      currentLabel: hydroLogged
          ? UnitConverter.formatHydration(hydrationMl, prefs.hydrationUnit)
          : '—',
      targetLabel: UnitConverter.formatHydration(
        prefs.targetHydrationMl,
        prefs.hydrationUnit,
      ),
      rawProgress: hydroRatio,
      isLogged: hydroLogged,
    ),
    TargetRingData(
      label: l10n.t('home_bento_sleep'),
      icon: Icons.bedtime_rounded,
      color: sleepTone.accent,
      containerColor: sleepTone.container,
      onContainerColor: sleepTone.onContainer,
      currentLabel:
          sleepLogged ? UnitConverter.formatSleepDuration(sleepMinutes) : '—',
      targetLabel: UnitConverter.formatSleepDuration(prefs.targetSleepMinutes),
      rawProgress: sleepRatio,
      isLogged: sleepLogged,
    ),
    TargetRingData(
      label: l10n.t('home_bento_activity'),
      icon: Icons.directions_run_rounded,
      color: actTone.accent,
      containerColor: actTone.container,
      onContainerColor: actTone.onContainer,
      currentLabel: actLogged
          ? UnitConverter.formatActivityDuration(activityMinutes)
          : '—',
      targetLabel: UnitConverter.formatActivityDuration(
        prefs.targetActivityMinutes,
      ),
      rawProgress: actRatio,
      isLogged: actLogged,
    ),
  ];
}

/// Concentric Material 3 Expressive progress rings inspired by Apple Health / Google Fit.
///
/// Renders outer -> inner rings with translucent tracks, rounded stroke caps,
/// smooth tween animation, and a clean center completion counter.
class ConcentricProgressRings extends StatelessWidget {
  const ConcentricProgressRings({
    super.key,
    required this.rings,
    this.size = 136,
    this.strokeWidth = 11.5,
    this.ringGap = 5.0,
    this.centerWidget,
  });

  final List<TargetRingData> rings;
  final double size;
  final double strokeWidth;
  final double ringGap;
  final Widget? centerWidget;

  @override
  Widget build(BuildContext context) {
    final surfaceColor = Theme.of(context).colorScheme.surface;
    final progressKey =
        rings.map((r) => r.clampedProgress.toStringAsFixed(3)).join('_');

    return TweenAnimationBuilder<double>(
      key: ValueKey('rings_$progressKey'),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size.square(size),
                painter: _ConcentricRingsPainter(
                  rings: rings,
                  animationFactor: t,
                  strokeWidth: strokeWidth,
                  ringGap: ringGap,
                  surfaceColor: surfaceColor,
                ),
              ),
              if (child != null) child,
            ],
          ),
        );
      },
      child: centerWidget,
    );
  }
}

class _ConcentricRingsPainter extends CustomPainter {
  _ConcentricRingsPainter({
    required this.rings,
    required this.animationFactor,
    required this.strokeWidth,
    required this.ringGap,
    required this.surfaceColor,
  });

  final List<TargetRingData> rings;
  final double animationFactor;
  final double strokeWidth;
  final double ringGap;
  final Color surfaceColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = (math.min(size.width, size.height) - strokeWidth) / 2;
    const startAngle = -math.pi / 2;
    const fullCircle = math.pi * 2;

    for (var i = 0; i < rings.length; i++) {
      final ring = rings[i];
      final radius = maxRadius - i * (strokeWidth + ringGap);
      if (radius <= strokeWidth * 0.6) continue;

      final rect = Rect.fromCircle(center: center, radius: radius);

      // Soft tinted ring track
      final trackPaint = Paint()
        ..color = ring.color.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawCircle(center, radius, trackPaint);

      final animatedProgress = ring.clampedProgress * animationFactor;
      if (animatedProgress <= 0.001) continue;

      final sweepAngle = animatedProgress >= 0.999
          ? fullCircle
          : math.max(0.06, fullCircle * animatedProgress);

      // Subtle darker overlap shadow at the tip when full circle closes
      if (animatedProgress >= 0.999) {
        final fullPaint = Paint()
          ..color = ring.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth;
        canvas.drawCircle(center, radius, fullPaint);

        // Crisp subtle completion marker at 12 o'clock
        final markerCenter = Offset(center.dx, center.dy - radius);
        final dotPaint = Paint()
          ..color = surfaceColor.withValues(alpha: 0.85)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(markerCenter, strokeWidth * 0.24, dotPaint);
      } else {
        final arcPaint = Paint()
          ..color = ring.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(rect, startAngle, sweepAngle, false, arcPaint);

        // Subtle crisp highlight dot on leading rounded cap
        final tipAngle = startAngle + sweepAngle;
        final tipCenter = Offset(
          center.dx + radius * math.cos(tipAngle),
          center.dy + radius * math.sin(tipAngle),
        );
        final tipPaint = Paint()
          ..color = surfaceColor.withValues(alpha: 0.65)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(tipCenter, strokeWidth * 0.18, tipPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ConcentricRingsPainter oldDelegate) {
    return oldDelegate.animationFactor != animationFactor ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.ringGap != ringGap ||
        oldDelegate.surfaceColor != surfaceColor ||
        oldDelegate.rings != rings;
  }
}

/// Flat Material 3 Expressive section displaying the 3 concentric daily rings
/// alongside a clear legend of Hydration, Sleep, and Activity vs. personal targets.
class DailyTargetsRingsSection extends StatelessWidget {
  const DailyTargetsRingsSection({
    super.key,
    required this.title,
    this.subtitle,
    required this.rings,
    this.onTap,
    this.onEditTargets,
  });

  final String title;
  final String? subtitle;
  final List<TargetRingData> rings;
  final VoidCallback? onTap;
  final VoidCallback? onEditTargets;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final closedCount = rings.where((r) => r.isReached).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.track_changes_rounded,
              size: 18,
              color: scheme.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.35,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            if (onEditTargets != null)
              IconButton(
                onPressed: onEditTargets,
                tooltip: l10n.t('targets_customize'),
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.tune_rounded,
                  size: 19,
                  color: scheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  ConcentricProgressRings(
                    rings: rings,
                    size: 132,
                    strokeWidth: 11.5,
                    ringGap: 4.5,
                    centerWidget: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.tf('targets_rings_closed', {
                            'closed': closedCount,
                          }),
                          style: AppTypography.tabular(
                            theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: closedCount == rings.length
                                  ? scheme.primary
                                  : scheme.onSurface,
                            ),
                          ),
                        ),
                        Text(
                          l10n.t('targets_rings_label'),
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 10,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < rings.length; i++) ...[
                          if (i > 0) const SizedBox(height: 12),
                          _RingLegendRow(ring: rings[i]),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RingLegendRow extends StatelessWidget {
  const _RingLegendRow({required this.ring});

  final TargetRingData ring;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: ring.containerColor,
            shape: BoxShape.circle,
          ),
          child: Icon(
            ring.icon,
            size: 15,
            color: ring.onContainerColor,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ring.label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                '${ring.currentLabel} / ${ring.targetLabel}',
                style: AppTypography.tabular(
                  theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ring.isLogged
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant,
                  ),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        if (ring.isReached)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: ring.containerColor,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_rounded,
                  size: 13,
                  color: ring.onContainerColor,
                ),
                const SizedBox(width: 2),
                Text(
                  '${ring.percent}%',
                  style: AppTypography.tabular(
                    theme.textTheme.labelSmall?.copyWith(
                      color: ring.onContainerColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Text(
            ring.isLogged ? '${ring.percent}%' : '—',
            style: AppTypography.tabular(
              theme.textTheme.labelMedium?.copyWith(
                color: ring.isLogged ? ring.color : scheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}
