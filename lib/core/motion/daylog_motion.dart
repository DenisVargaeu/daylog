import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:go_router/go_router.dart';

/// Transition flavors supported by [DaylogMotion.buildPage].
enum DaylogPageTransitionStyle {
  /// Fluid horizontal shared-axis slide + depth fade (default pushed pages).
  sharedAxisHorizontal,

  /// Gentle vertical lift + fade (onboarding, modal-like standalone flows).
  modalVertical,

  /// Subtle fade + crisp micro-scale (info and lightweight secondary views).
  fadeScale,
}

/// A [Curve] driven by real Flutter [SpringSimulation] physics, inspired by
/// Xiaomi HyperOS tactile springs and Material 3 Expressive motion.
///
/// Maps `t` in `[0.0, 1.0]` smoothly through the spring trajectory so widgets
/// like `AnimatedContainer`, `TweenAnimationBuilder`, and `CurvedAnimation`
/// inherit genuine spring feel without managing a manual `Ticker`.
class DaylogSpringCurve extends Curve {
  DaylogSpringCurve({
    required this.description,
    this.durationSeconds = 0.45,
  }) : _simulation = SpringSimulation(description, 0.0, 1.0, 0.0);

  final SpringDescription description;
  final double durationSeconds;
  final SpringSimulation _simulation;

  @override
  double transformInternal(double t) {
    if (t <= 0.0) return 0.0;
    if (t >= 1.0) return 1.0;
    return _simulation.x(t * durationSeconds);
  }
}

/// Centralized animation system for **Daylog**, harmonizing:
/// - **Xiaomi HyperOS** tactile spring physics,
/// - **Apple Liquid Glass** fluid translucent transitions & light accents, and
/// - **Material 3 Expressive** emphasized easing & spatial continuity.
///
/// Every duration and curve helper automatically respects system reduced-motion
/// accessibility settings via [reduceMotion] and [resolveDuration].
abstract final class DaylogMotion {
  // ---------------------------------------------------------------------------
  // Canonical Durations
  // ---------------------------------------------------------------------------

  /// Ultra-fast micro-feedback (press down, subtle highlight shifts).
  static const Duration instant = Duration(milliseconds: 95);

  /// Tactile interactive response (chips, toggles, nav indicators, press release).
  static const Duration quick = Duration(milliseconds: 180);

  /// Standard spatial transition (tabs, card switches, list inserts/removals).
  static const Duration standard = Duration(milliseconds: 280);

  /// Emphasized screen & detail panel transition (page push, expand/collapse).
  static const Duration medium = Duration(milliseconds: 360);

  /// Deliberate data visualization motion (progress bars, numeric counters, charts).
  static const Duration emphasized = Duration(milliseconds: 520);

  /// Signature concentric rings sweep duration.
  static const Duration rings = Duration(milliseconds: 680);

  /// Calm shimmer sweep cycle for loading placeholders.
  static const Duration shimmer = Duration(milliseconds: 1450);

  /// Per-item stagger offset for calm cascading dashboard/list entrances.
  static const Duration staggerStep = Duration(milliseconds: 42);

  /// Upper cap for stagger delay so lower items never feel sluggish.
  static const Duration maxStaggerDelay = Duration(milliseconds: 260);

  // ---------------------------------------------------------------------------
  // HyperOS-Inspired Spring Physics
  // ---------------------------------------------------------------------------

  /// Snappy, controlled spring for press release, switches, and nav pills.
  static const SpringDescription springResponsive = SpringDescription(
    mass: 1.0,
    stiffness: 480.0,
    damping: 34.0,
  );

  /// Fluid expressive spring with gentle organic settle for orbs, cards, sheets.
  static const SpringDescription springExpressive = SpringDescription(
    mass: 1.0,
    stiffness: 320.0,
    damping: 26.0,
  );

  /// Calm, zero-jitter spring for page glides and dashboard reveals.
  static const SpringDescription springGentle = SpringDescription(
    mass: 1.0,
    stiffness: 230.0,
    damping: 26.0,
  );

  // ---------------------------------------------------------------------------
  // Material 3 Expressive & Spring Curves
  // ---------------------------------------------------------------------------

  /// M3 Emphasized Decelerate — crisp arrival with long silky settle.
  static const Curve emphasizedDecelerate = Cubic(0.05, 0.70, 0.10, 1.00);

  /// M3 Emphasized Accelerate — clean exit.
  static const Curve emphasizedAccelerate = Cubic(0.30, 0.00, 0.80, 0.15);

  /// M3 Standard curve for symmetrical state changes.
  static const Curve standardCurve = Cubic(0.20, 0.00, 0.00, 1.00);

  /// Tactile spring curve for buttons, switches, checkboxes, and pop-ins.
  static final Curve springPop = DaylogSpringCurve(
    description: springResponsive,
    durationSeconds: 0.34,
  );

  /// Fluid spring curve for cards, indicators, and expressive reveals.
  static final Curve springFluid = DaylogSpringCurve(
    description: springExpressive,
    durationSeconds: 0.44,
  );

  // ---------------------------------------------------------------------------
  // Standard Interactive Scale & Slide Constants
  // ---------------------------------------------------------------------------

  static const double pressScaleCard = 0.978;
  static const double pressScaleButton = 0.955;
  static const double pressScaleOrb = 0.91;
  static const double revealSlideOffsetY = 14.0;

  // ---------------------------------------------------------------------------
  // Accessibility / Reduced-Motion Helpers
  // ---------------------------------------------------------------------------

  /// Returns `true` when the user has requested reduced or disabled animations
  /// at the OS level.
  static bool reduceMotion(BuildContext context) {
    final mq = MediaQuery.maybeOf(context);
    if (mq == null) return false;
    return mq.disableAnimations || mq.accessibleNavigation;
  }

  /// Resolves [duration] to [Duration.zero] when reduced motion is active.
  static Duration resolveDuration(BuildContext context, Duration duration) {
    return reduceMotion(context) ? Duration.zero : duration;
  }

  /// Computes a capped stagger delay for index [index].
  static Duration staggerDelayFor(int index) {
    if (index <= 0) return Duration.zero;
    final ms = (index * staggerStep.inMilliseconds)
        .clamp(0, maxStaggerDelay.inMilliseconds);
    return Duration(milliseconds: ms);
  }

  // ---------------------------------------------------------------------------
  // Centralized GoRouter Page Transitions
  // ---------------------------------------------------------------------------

  /// Builds a consistent, reduced-motion-aware [CustomTransitionPage] with
  /// Material 3 Expressive spatial continuity and fluid parallax depth.
  static CustomTransitionPage<T> buildPage<T>({
    required LocalKey key,
    required Widget child,
    DaylogPageTransitionStyle style =
        DaylogPageTransitionStyle.sharedAxisHorizontal,
    Duration? duration,
  }) {
    final forwardDuration = duration ?? medium;
    const reverseDuration = standard;

    return CustomTransitionPage<T>(
      key: key,
      child: child,
      transitionDuration: forwardDuration,
      reverseTransitionDuration: reverseDuration,
      transitionsBuilder: (context, animation, secondaryAnimation, pageChild) {
        if (reduceMotion(context)) {
          return FadeTransition(opacity: animation, child: pageChild);
        }

        final primary = CurvedAnimation(
          parent: animation,
          curve: emphasizedDecelerate,
          reverseCurve: emphasizedAccelerate,
        );
        final secondary = CurvedAnimation(
          parent: secondaryAnimation,
          curve: emphasizedDecelerate,
          reverseCurve: emphasizedAccelerate,
        );

        switch (style) {
          case DaylogPageTransitionStyle.sharedAxisHorizontal:
            final slideIn = Tween<Offset>(
              begin: const Offset(0.085, 0.0),
              end: Offset.zero,
            ).animate(primary);
            final scaleIn = Tween<double>(begin: 0.982, end: 1.0).animate(
              primary,
            );
            final slideOut = Tween<Offset>(
              begin: Offset.zero,
              end: const Offset(-0.045, 0.0),
            ).animate(secondary);
            final scaleOut = Tween<double>(begin: 1.0, end: 0.985).animate(
              secondary,
            );

            return SlideTransition(
              position: slideOut,
              child: ScaleTransition(
                scale: scaleOut,
                child: FadeTransition(
                  opacity: primary,
                  child: SlideTransition(
                    position: slideIn,
                    child: ScaleTransition(
                      scale: scaleIn,
                      child: pageChild,
                    ),
                  ),
                ),
              ),
            );

          case DaylogPageTransitionStyle.modalVertical:
            final slideUp = Tween<Offset>(
              begin: const Offset(0.0, 0.06),
              end: Offset.zero,
            ).animate(primary);
            final scaleIn = Tween<double>(begin: 0.975, end: 1.0).animate(
              primary,
            );
            return FadeTransition(
              opacity: primary,
              child: SlideTransition(
                position: slideUp,
                child: ScaleTransition(
                  scale: scaleIn,
                  child: pageChild,
                ),
              ),
            );

          case DaylogPageTransitionStyle.fadeScale:
            final scaleIn = Tween<double>(begin: 0.965, end: 1.0).animate(
              primary,
            );
            return FadeTransition(
              opacity: primary,
              child: ScaleTransition(
                scale: scaleIn,
                child: pageChild,
              ),
            );
        }
      },
    );
  }
}
