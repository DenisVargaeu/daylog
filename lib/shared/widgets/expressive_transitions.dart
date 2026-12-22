import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/motion/daylog_motion.dart';

/// Material 3 Expressive + HyperOS fluid page transition for pushed routes in
/// [GoRouter], backed by [DaylogMotion.buildPage].
CustomTransitionPage<T> buildExpressiveSlidePage<T>({
  required LocalKey key,
  required Widget child,
  DaylogPageTransitionStyle style =
      DaylogPageTransitionStyle.sharedAxisHorizontal,
  Duration? duration,
}) {
  return DaylogMotion.buildPage<T>(
    key: key,
    child: child,
    style: style,
    duration: duration,
  );
}

/// Directional horizontal slide + fade switcher for card/category transitions
/// inside a screen (e.g. Journal focus tabs, Analytics category chips & periods).
///
/// Automatically respects OS reduced-motion preferences via [DaylogMotion].
class ExpressiveSlideSwitcher extends StatelessWidget {
  const ExpressiveSlideSwitcher({
    super.key,
    required this.child,
    this.transitionDirection = 1,
    this.duration = DaylogMotion.standard,
  });

  final Widget child;
  final int transitionDirection;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final effectiveDuration = DaylogMotion.resolveDuration(context, duration);
    if (effectiveDuration == Duration.zero) {
      return child;
    }

    final dir = transitionDirection >= 0 ? 1.0 : -1.0;

    return AnimatedSwitcher(
      duration: effectiveDuration,
      reverseDuration: DaylogMotion.quick,
      switchInCurve: DaylogMotion.emphasizedDecelerate,
      switchOutCurve: DaylogMotion.emphasizedAccelerate,
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          alignment: Alignment.topCenter,
          children: [
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        );
      },
      transitionBuilder: (widget, animation) {
        final isIncoming = widget.key == child.key;
        final beginOffset =
            isIncoming ? Offset(dir * 0.055, 0) : Offset(-dir * 0.035, 0);
        final offsetAnim = Tween<Offset>(
          begin: beginOffset,
          end: Offset.zero,
        ).animate(animation);
        final scaleAnim = Tween<double>(
          begin: isIncoming ? 0.985 : 1.0,
          end: 1.0,
        ).animate(animation);

        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: offsetAnim,
            child: ScaleTransition(
              scale: scaleAnim,
              child: widget,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

/// Animated container for [StatefulShellRoute] branches that preserves every
/// branch's navigation & scroll state while gliding smoothly with a directional
/// horizontal slide + subtle scale + fade whenever the user switches tabs.
class AnimatedBranchContainer extends StatefulWidget {
  const AnimatedBranchContainer({
    super.key,
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  State<AnimatedBranchContainer> createState() =>
      _AnimatedBranchContainerState();
}

class _AnimatedBranchContainerState extends State<AnimatedBranchContainer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _previousIndex = 0;
  int _direction = 1;

  @override
  void initState() {
    super.initState();
    _previousIndex = widget.currentIndex;
    _controller = AnimationController(
      vsync: this,
      duration: DaylogMotion.standard,
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant AnimatedBranchContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIndex != oldWidget.currentIndex) {
      _previousIndex = oldWidget.currentIndex;
      _direction = widget.currentIndex > oldWidget.currentIndex ? 1 : -1;
      if (DaylogMotion.reduceMotion(context)) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = DaylogMotion.emphasizedDecelerate.transform(
          _controller.value,
        );
        final isAnimating = _controller.isAnimating;

        return Stack(
          fit: StackFit.expand,
          children: [
            for (var i = 0; i < widget.children.length; i++)
              _buildBranch(
                index: i,
                child: widget.children[i],
                t: t,
                isAnimating: isAnimating,
              ),
          ],
        );
      },
    );
  }

  Widget _buildBranch({
    required int index,
    required Widget child,
    required double t,
    required bool isAnimating,
  }) {
    final isCurrent = index == widget.currentIndex;
    final isLeaving = isAnimating && index == _previousIndex && !isCurrent;

    if (!isCurrent && !isLeaving) {
      return Offstage(
        offstage: true,
        child: TickerMode(
          enabled: false,
          child: child,
        ),
      );
    }

    if (isCurrent) {
      final dx = (1.0 - t) * 0.055 * _direction;
      final scale = 0.985 + (0.015 * t);
      return TickerMode(
        enabled: true,
        child: Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: FractionalTranslation(
            translation: Offset(dx, 0),
            child: Transform.scale(
              scale: scale,
              child: child,
            ),
          ),
        ),
      );
    }

    // Outgoing branch smoothly glides away and fades out without accepting input.
    final dx = -t * 0.04 * _direction;
    return IgnorePointer(
      ignoring: true,
      child: TickerMode(
        enabled: false,
        child: Opacity(
          opacity: (1.0 - t).clamp(0.0, 1.0),
          child: FractionalTranslation(
            translation: Offset(dx, 0),
            child: child,
          ),
        ),
      ),
    );
  }
}
