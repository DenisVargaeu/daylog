import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/motion/daylog_motion.dart';
import '../../core/theme/app_shapes.dart';
import 'daylog_logo.dart';
import 'daylog_motion_widgets.dart';

/// Material 3 Expressive morphing scalloped loading indicator inspired by
/// Android 16's organic `LoadingIndicator`.
class ExpressiveLoadingIndicator extends StatefulWidget {
  const ExpressiveLoadingIndicator({
    super.key,
    this.size = 48,
    this.color,
    this.containerColor,
    this.showContainer = true,
  });

  final double size;
  final Color? color;
  final Color? containerColor;
  final bool showContainer;

  @override
  State<ExpressiveLoadingIndicator> createState() =>
      _ExpressiveLoadingIndicatorState();
}

class _ExpressiveLoadingIndicatorState extends State<ExpressiveLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fillColor = widget.color ?? scheme.primary;
    final bgColor =
        widget.containerColor ?? scheme.primaryContainer.withValues(alpha: 0.7);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final rotation = t * 2 * math.pi;
        // Morph smoothly between 4-lobe clover and 8-lobe scallop
        final morph = 0.5 + 0.5 * math.sin(t * 4 * math.pi);

        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _ScallopLoaderPainter(
              rotation: rotation,
              morph: morph,
              fillColor: fillColor,
              containerColor: widget.showContainer ? bgColor : null,
            ),
          ),
        );
      },
    );
  }
}

class _ScallopLoaderPainter extends CustomPainter {
  const _ScallopLoaderPainter({
    required this.rotation,
    required this.morph,
    required this.fillColor,
    required this.containerColor,
  });

  final double rotation;
  final double morph;
  final Color fillColor;
  final Color? containerColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.shortestSide / 2;

    if (containerColor != null) {
      canvas.drawCircle(
        center,
        outerRadius,
        Paint()..color = containerColor!,
      );
    }

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    final baseR = outerRadius * (containerColor != null ? 0.56 : 0.78);
    final amp4 = baseR * 0.17 * (1.0 - morph * 0.45);
    final amp8 = baseR * 0.11 * morph;
    const steps = 96;
    final path = Path();

    for (var i = 0; i <= steps; i++) {
      final angle = (i / steps) * 2 * math.pi;
      final r = baseR + amp4 * math.cos(4 * angle) + amp8 * math.cos(8 * angle);
      final x = r * math.cos(angle);
      final y = r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();

    canvas.drawPath(path, Paint()..color = fillColor);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ScallopLoaderPainter oldDelegate) {
    return rotation != oldDelegate.rotation ||
        morph != oldDelegate.morph ||
        fillColor != oldDelegate.fillColor ||
        containerColor != oldDelegate.containerColor;
  }
}

/// Centered Material 3 Expressive loading placeholder used inside screens
/// while local SQLite data loads.
class ExpressiveLoadingView extends StatelessWidget {
  const ExpressiveLoadingView({
    super.key,
    this.label = 'Loading your journal...',
  });

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ExpressiveLoadingIndicator(size: 56),
            const SizedBox(height: 16),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 22),
            DaylogShimmer(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 210,
                    height: 12,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: 148,
                    height: 10,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Material 3 Expressive wavy progress indicator for daily check-in progress
/// and habit completion visualization.
class ExpressiveWavyProgress extends StatelessWidget {
  const ExpressiveWavyProgress({
    super.key,
    required this.value,
    this.height = 10,
    this.activeColor,
    this.trackColor,
  });

  final double value;
  final double height;
  final Color? activeColor;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final clamped = value.clamp(0.0, 1.0);
    final duration = DaylogMotion.resolveDuration(
      context,
      DaylogMotion.emphasized,
    );
    return SizedBox(
      height: height,
      width: double.infinity,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: clamped),
        duration: duration,
        curve: DaylogMotion.emphasizedDecelerate,
        builder: (context, animatedValue, _) {
          return CustomPaint(
            painter: _WavyProgressPainter(
              progress: animatedValue,
              activeColor: activeColor ?? scheme.primary,
              trackColor: trackColor ?? scheme.surfaceContainerHighest,
            ),
          );
        },
      ),
    );
  }
}

class _WavyProgressPainter extends CustomPainter {
  const _WavyProgressPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  final double progress;
  final Color activeColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final strokeW = math.max(3.5, size.height * 0.42);
    final splitX = size.width * progress;

    // Inactive straight pill track
    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final trackStart = progress > 0.01
        ? math.min(size.width, splitX + strokeW * 1.4)
        : strokeW / 2;
    if (trackStart < size.width - strokeW / 2) {
      canvas.drawLine(
        Offset(trackStart, midY),
        Offset(size.width - strokeW / 2, midY),
        trackPaint,
      );
    }

    // Active M3 Expressive wavy path
    if (progress > 0.01) {
      final activePaint = Paint()
        ..color = activeColor
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      final startX = strokeW / 2;
      final endX = math.max(startX + 1, splitX - strokeW / 2);
      final amp = math.min(size.height * 0.28, 3.0);
      const wavelength = 22.0;

      final path = Path();
      final segments = math.max(8, ((endX - startX) / 2.5).ceil());
      for (var i = 0; i <= segments; i++) {
        final x = startX + (endX - startX) * (i / segments);
        final y = midY + math.sin((x / wavelength) * 2 * math.pi) * amp;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, activePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WavyProgressPainter oldDelegate) {
    return progress != oldDelegate.progress ||
        activeColor != oldDelegate.activeColor ||
        trackColor != oldDelegate.trackColor;
  }
}

/// Subtle tactile HyperOS spring scale wrapper for buttons & cards.
class ExpressiveTapScale extends StatelessWidget {
  const ExpressiveTapScale({
    super.key,
    required this.child,
    this.onTap,
    this.scaleDown = DaylogMotion.pressScaleCard,
    this.enableHaptics = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scaleDown;
  final bool enableHaptics;

  @override
  Widget build(BuildContext context) {
    return DaylogSpringPress(
      onTap: onTap,
      pressedScale: scaleDown,
      enableHaptics: enableHaptics,
      child: child,
    );
  }
}

/// Branded Material 3 Expressive startup loading screen shown briefly when
/// opening Daylog, then smoothly cross-fading into the app.
///
/// Uses a strictly finite animation controller so once finished it completely
/// unmounts and leaves zero background timers or animations running.
class DaylogLaunchOverlay extends StatefulWidget {
  const DaylogLaunchOverlay({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 700),
  });

  final Widget child;
  final Duration duration;

  @override
  State<DaylogLaunchOverlay> createState() => _DaylogLaunchOverlayState();
}

class _DaylogLaunchOverlayState extends State<DaylogLaunchOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _finished = true);
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_finished || DaylogMotion.reduceMotion(context)) return widget.child;

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              // Hold cleanly through 0..0.72, then fade & subtly scale out
              final fadeOut =
                  t < 0.72 ? 1.0 : (1.0 - ((t - 0.72) / 0.28)).clamp(0.0, 1.0);
              final logoScale = Curves.easeOutBack.transform(
                (t / 0.45).clamp(0.0, 1.0),
              );
              final progress = Curves.easeInOutCubic.transform(
                (t / 0.72).clamp(0.0, 1.0),
              );

              return IgnorePointer(
                ignoring: fadeOut < 0.1,
                child: Opacity(
                  opacity: fadeOut,
                  child: ColoredBox(
                    color: scheme.surface,
                    child: SafeArea(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 40),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Transform.scale(
                                scale: 0.85 + 0.15 * logoScale,
                                child: Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: scheme.primaryContainer
                                        .withValues(alpha: 0.55),
                                    borderRadius: BorderRadius.circular(
                                      AppShapes.heroRadius + 6,
                                    ),
                                  ),
                                  child: const DaylogLogo(
                                    size: 76,
                                    useThemeColors: true,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 22),
                              Text(
                                'Daylog',
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  color: scheme.onSurface,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                context.l10n.t('launch_subtitle'),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 28),
                              SizedBox(
                                width: 168,
                                child: CustomPaint(
                                  size: const Size(168, 12),
                                  painter: _WavyProgressPainter(
                                    progress: progress,
                                    activeColor: scheme.primary,
                                    trackColor: scheme.surfaceContainerHighest,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                context.l10n.t('settings_offline_banner'),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
