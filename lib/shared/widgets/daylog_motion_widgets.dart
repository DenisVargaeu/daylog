import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../../core/motion/daylog_motion.dart';
import '../../core/theme/app_typography.dart';

/// HyperOS-inspired real spring-physics press wrapper providing responsive
/// scale and subtle opacity feedback for buttons, cards, chips, and nav items.
class DaylogSpringPress extends StatefulWidget {
  const DaylogSpringPress({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = DaylogMotion.pressScaleCard,
    this.pressedOpacity = 0.92,
    this.enableHaptics = true,
    this.hitTestBehavior = HitTestBehavior.translucent,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final double pressedOpacity;
  final bool enableHaptics;
  final HitTestBehavior hitTestBehavior;

  @override
  State<DaylogSpringPress> createState() => _DaylogSpringPressState();
}

class _DaylogSpringPressState extends State<DaylogSpringPress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(
      vsync: this,
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _animateTo(double target, {bool spring = false}) {
    if (!mounted) return;
    if (DaylogMotion.reduceMotion(context)) {
      _controller.value = 1.0;
      return;
    }
    if (spring) {
      final simulation = SpringSimulation(
        DaylogMotion.springResponsive,
        _controller.value,
        target,
        0.0,
      );
      _controller.animateWith(simulation);
    } else {
      _controller.animateTo(
        target,
        duration: DaylogMotion.instant,
        curve: Curves.easeOutCubic,
      );
    }
  }

  bool get _interactive => widget.onTap != null || widget.onLongPress != null;

  @override
  Widget build(BuildContext context) {
    if (!_interactive) return widget.child;

    return Listener(
      behavior: widget.hitTestBehavior,
      onPointerDown: (_) => _animateTo(widget.pressedScale),
      onPointerUp: (_) => _animateTo(1.0, spring: true),
      onPointerCancel: (_) => _animateTo(1.0, spring: true),
      child: GestureDetector(
        behavior: widget.hitTestBehavior,
        onTap: widget.onTap == null
            ? null
            : () {
                if (widget.enableHaptics) {
                  HapticFeedback.selectionClick();
                }
                widget.onTap!();
              },
        onLongPress: widget.onLongPress,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final scale = _controller.value.clamp(0.85, 1.06);
            final span = (1.0 - widget.pressedScale).abs();
            final progress =
                span > 0.001 ? ((1.0 - scale) / span).clamp(0.0, 1.0) : 0.0;
            final opacity =
                lerpDouble(1.0, widget.pressedOpacity, progress) ?? 1.0;
            return Opacity(
              opacity: opacity,
              child: Transform.scale(
                scale: scale,
                child: child,
              ),
            );
          },
          child: widget.child,
        ),
      ),
    );
  }
}

/// Tasteful Apple Liquid Glass-inspired translucent surface with bounded
/// backdrop blur, delicate top specular reflection, and fine luminance rim.
///
/// Designed exclusively for focal chrome (navigation dock, floating action
/// surfaces, and feedback banners) — never for full-screen glass clutter.
/// Automatically disables expensive backdrop blur when reduced motion is active.
class DaylogLiquidGlassSurface extends StatelessWidget {
  const DaylogLiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = BorderRadius.zero,
    this.blurSigma = 14.0,
    this.tintColor,
    this.opacity,
    this.showTopBorder = true,
    this.showAllBorders = false,
    this.showSpecularHighlight = true,
    this.padding,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final double blurSigma;
  final Color? tintColor;
  final double? opacity;
  final bool showTopBorder;
  final bool showAllBorders;
  final bool showSpecularHighlight;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final reduce = DaylogMotion.reduceMotion(context);

    final baseTint = tintColor ??
        (isDark ? scheme.surfaceContainer : scheme.surfaceContainerLowest);
    final effectiveOpacity =
        opacity ?? (reduce ? 0.96 : (isDark ? 0.80 : 0.84));
    final rimColor = isDark
        ? Colors.white.withValues(alpha: 0.11)
        : Colors.white.withValues(alpha: 0.72);
    final outlineColor = scheme.outlineVariant.withValues(
      alpha: isDark ? 0.28 : 0.34,
    );

    final decorated = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: baseTint.withValues(alpha: effectiveOpacity),
        borderRadius: borderRadius,
        gradient: showSpecularHighlight
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  (isDark ? Colors.white : Colors.white).withValues(
                    alpha: isDark ? 0.06 : 0.34,
                  ),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.45],
              )
            : null,
        border: showAllBorders
            ? Border.all(color: outlineColor, width: 1)
            : (showTopBorder
                ? Border(
                    top: BorderSide(
                      color: Color.alphaBlend(rimColor, outlineColor),
                      width: 1,
                    ),
                  )
                : null),
      ),
      child: child,
    );

    if (reduce || blurSigma <= 0) {
      return ClipRRect(borderRadius: borderRadius, child: decorated);
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: decorated,
      ),
    );
  }
}

/// Calm single-shot staggered entrance animation (fade + gentle upward glide)
/// for dashboard blocks, analytics sections, and empty states.
///
/// Uses one finite `AnimationController` with zero lingering timers and
/// renders immediately with zero motion under OS reduced-motion settings.
class DaylogStaggeredReveal extends StatefulWidget {
  const DaylogStaggeredReveal({
    super.key,
    required this.child,
    this.index = 0,
    this.duration = DaylogMotion.medium,
    this.slideY = DaylogMotion.revealSlideOffsetY,
    this.initialScale = 0.985,
  });

  final Widget child;
  final int index;
  final Duration duration;
  final double slideY;
  final double initialScale;

  @override
  State<DaylogStaggeredReveal> createState() => _DaylogStaggeredRevealState();
}

class _DaylogStaggeredRevealState extends State<DaylogStaggeredReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    if (DaylogMotion.reduceMotion(context)) {
      _controller.value = 1.0;
      return;
    }

    final delay = DaylogMotion.staggerDelayFor(widget.index);
    if (delay == Duration.zero) {
      _controller.forward();
    } else {
      Future<void>.delayed(delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (DaylogMotion.reduceMotion(context)) return widget.child;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = DaylogMotion.emphasizedDecelerate.transform(
          _controller.value,
        );
        final dy = (1.0 - t) * widget.slideY;
        final scale = lerpDouble(widget.initialScale, 1.0, t) ?? 1.0;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, dy),
            child: Transform.scale(
              scale: scale,
              alignment: Alignment.topCenter,
              child: child,
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Smoothly animates a numeric value (`double`) between updates with tabular
/// numerals (ideal for BMI values, percentages, hydration totals, counts).
class DaylogAnimatedNumber extends StatelessWidget {
  const DaylogAnimatedNumber({
    super.key,
    required this.value,
    required this.builder,
    this.duration = DaylogMotion.emphasized,
    this.curve = DaylogMotion.emphasizedDecelerate,
  });

  final double value;
  final Widget Function(BuildContext context, double animatedValue) builder;
  final Duration duration;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    final effectiveDuration = DaylogMotion.resolveDuration(context, duration);
    if (effectiveDuration == Duration.zero) {
      return builder(context, value);
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: effectiveDuration,
      curve: curve,
      builder: (context, animatedValue, _) => builder(context, animatedValue),
    );
  }
}

/// Animated text switcher for formatted metric values (e.g. `7h 30m`, `1.8 L`)
/// that smoothly slides and cross-fades whenever the displayed value changes.
class DaylogAnimatedMetricText extends StatelessWidget {
  const DaylogAnimatedMetricText({
    super.key,
    required this.text,
    this.style,
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
    this.textAlign,
  });

  final String text;
  final TextStyle? style;
  final int maxLines;
  final TextOverflow overflow;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final duration = DaylogMotion.resolveDuration(
      context,
      DaylogMotion.standard,
    );

    final textWidget = Text(
      text,
      key: ValueKey(text),
      style: AppTypography.tabular(style),
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign,
    );

    if (duration == Duration.zero) return textWidget;

    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: DaylogMotion.emphasizedDecelerate,
      switchOutCurve: DaylogMotion.emphasizedAccelerate,
      transitionBuilder: (child, animation) {
        final slide = Tween<Offset>(
          begin: const Offset(0, 0.22),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: slide, child: child),
        );
      },
      child: textWidget,
    );
  }
}

/// Gradually reveals a chart card (fade + calm rise + subtle scale settle)
/// whenever a chart appears or its time range changes.
class DaylogChartReveal extends StatefulWidget {
  const DaylogChartReveal({
    super.key,
    required this.child,
    this.delayIndex = 0,
  });

  final Widget child;
  final int delayIndex;

  @override
  State<DaylogChartReveal> createState() => _DaylogChartRevealState();
}

class _DaylogChartRevealState extends State<DaylogChartReveal> {
  @override
  Widget build(BuildContext context) {
    return DaylogStaggeredReveal(
      index: widget.delayIndex,
      duration: DaylogMotion.emphasized,
      slideY: 16.0,
      initialScale: 0.975,
      child: widget.child,
    );
  }
}

/// Spring-popping animated check/selection badge for checkboxes, habits,
/// medication check-offs, and radio indicators.
class DaylogAnimatedCheckBadge extends StatelessWidget {
  const DaylogAnimatedCheckBadge({
    super.key,
    required this.checked,
    required this.activeColor,
    required this.activeForeground,
    this.size = 24,
    this.icon = Icons.check_rounded,
  });

  final bool checked;
  final Color activeColor;
  final Color activeForeground;
  final double size;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final duration = DaylogMotion.resolveDuration(context, DaylogMotion.quick);

    return AnimatedContainer(
      duration: duration,
      curve: DaylogMotion.springPop,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: checked ? activeColor : Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(
          color: checked
              ? activeColor
              : scheme.outlineVariant.withValues(alpha: 0.8),
          width: checked ? 0 : 1.8,
        ),
      ),
      child: AnimatedScale(
        scale: checked ? 1.0 : 0.0,
        duration: duration,
        curve: DaylogMotion.springPop,
        child: Icon(
          icon,
          size: size * 0.64,
          color: activeForeground,
        ),
      ),
    );
  }
}

/// Animated BMI visual indicator bar showing the 6 adult-only reference zones
/// with a smoothly sliding position marker (strictly informational).
class DaylogAnimatedBmiBar extends StatelessWidget {
  const DaylogAnimatedBmiBar({
    super.key,
    required this.bmi,
    required this.accentColor,
  });

  final double bmi;
  final Color accentColor;

  /// Maps BMI 15..45 cleanly onto 0..1 for visual orientation.
  double get _normalized => ((bmi - 15.0) / 30.0).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final duration = DaylogMotion.resolveDuration(
      context,
      DaylogMotion.emphasized,
    );

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: _normalized),
      duration: duration,
      curve: DaylogMotion.emphasizedDecelerate,
      builder: (context, pos, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final markerX = (width * pos).clamp(7.0, width - 7.0);
            return SizedBox(
              height: 18,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: Row(
                      children: [
                        // <18.5 (3.5/30)
                        Expanded(
                          flex: 12,
                          child: Container(
                            height: 6,
                            color: scheme.primary.withValues(alpha: 0.22),
                          ),
                        ),
                        const SizedBox(width: 2),
                        // 18.5-24.9 (6.5/30)
                        Expanded(
                          flex: 22,
                          child: Container(
                            height: 6,
                            color: accentColor.withValues(alpha: 0.55),
                          ),
                        ),
                        const SizedBox(width: 2),
                        // 25-29.9 (5/30)
                        Expanded(
                          flex: 17,
                          child: Container(
                            height: 6,
                            color: scheme.secondary.withValues(alpha: 0.35),
                          ),
                        ),
                        const SizedBox(width: 2),
                        // 30+ (15/30)
                        Expanded(
                          flex: 49,
                          child: Container(
                            height: 6,
                            color: scheme.outlineVariant.withValues(alpha: 0.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: markerX - 7,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: scheme.surface,
                          width: 2.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

/// Subtle GPU-friendly shimmer effect for loading skeletons.
///
/// Properly disposes its `AnimationController` and renders a calm static fill
/// when system reduced-motion is enabled.
class DaylogShimmer extends StatefulWidget {
  const DaylogShimmer({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  State<DaylogShimmer> createState() => _DaylogShimmerState();
}

class _DaylogShimmerState extends State<DaylogShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: DaylogMotion.shimmer,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (DaylogMotion.reduceMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (DaylogMotion.reduceMotion(context)) return widget.child;

    final scheme = Theme.of(context).colorScheme;
    final base = scheme.surfaceContainerHigh;
    final highlight = scheme.surfaceContainerLowest;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final slide = -1.2 + 2.4 * _controller.value;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(slide - 0.5, -0.2),
              end: Alignment(slide + 0.5, 0.2),
              colors: [base, highlight, base],
              stops: const [0.15, 0.5, 0.85],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Shows an animated floating feedback SnackBar with a spring-popping success,
/// error, or info icon badge.
void showDaylogFeedback(
  BuildContext context, {
  required String message,
  bool isError = false,
  IconData? icon,
  Duration duration = const Duration(seconds: 3),
}) {
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;
  final badgeBg = isError ? scheme.errorContainer : scheme.primaryContainer;
  final badgeFg = isError ? scheme.onErrorContainer : scheme.onPrimaryContainer;
  final resolvedIcon =
      icon ?? (isError ? Icons.error_outline_rounded : Icons.check_rounded);

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: duration,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        content: Row(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.65, end: 1.0),
              duration: DaylogMotion.resolveDuration(
                context,
                DaylogMotion.standard,
              ),
              curve: DaylogMotion.springPop,
              builder: (context, scale, child) => Transform.scale(
                scale: scale,
                child: child,
              ),
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: badgeBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(resolvedIcon, size: 17, color: badgeFg),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onInverseSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}
