import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Material 3 Expressive horizontal Shared-Axis slide + fade transition
/// for pushed pages in [GoRouter].
CustomTransitionPage<T> buildExpressiveSlidePage<T>({
  required LocalKey key,
  required Widget child,
  Duration duration = const Duration(milliseconds: 280),
}) {
  return CustomTransitionPage<T>(
    key: key,
    child: child,
    transitionDuration: duration,
    reverseTransitionDuration: const Duration(milliseconds: 230),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      final slideIn = Tween<Offset>(
        begin: const Offset(0.10, 0),
        end: Offset.zero,
      ).animate(curved);

      final secondaryCurved = CurvedAnimation(
        parent: secondaryAnimation,
        curve: Curves.easeOutCubic,
      );
      final slideOut = Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(-0.05, 0),
      ).animate(secondaryCurved);

      return SlideTransition(
        position: slideOut,
        child: FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: slideIn,
            child: child,
          ),
        ),
      );
    },
  );
}

/// Directional horizontal slide + fade switcher for card/category transitions
/// inside a screen (e.g. Journal focus tabs, Analytics category chips & periods).
///
/// Pass a monotonic [transitionDirection] (`1` for left-to-right / forward,
/// `-1` for right-to-left / backward) so cards glide naturally in the direction
/// the user tapped.
class ExpressiveSlideSwitcher extends StatelessWidget {
  const ExpressiveSlideSwitcher({
    super.key,
    required this.child,
    this.transitionDirection = 1,
    this.duration = const Duration(milliseconds: 260),
  });

  final Widget child;
  final int transitionDirection;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final dir = transitionDirection >= 0 ? 1.0 : -1.0;

    return AnimatedSwitcher(
      duration: duration,
      reverseDuration: const Duration(milliseconds: 190),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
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
            isIncoming ? Offset(dir * 0.06, 0) : Offset(-dir * 0.04, 0);
        final offsetAnim = Tween<Offset>(
          begin: beginOffset,
          end: Offset.zero,
        ).animate(animation);

        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: offsetAnim,
            child: widget,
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
      duration: const Duration(milliseconds: 280),
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant AnimatedBranchContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIndex != oldWidget.currentIndex) {
      _previousIndex = oldWidget.currentIndex;
      _direction = widget.currentIndex > oldWidget.currentIndex ? 1 : -1;
      _controller.forward(from: 0.0);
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
        final t = Curves.easeOutCubic.transform(_controller.value);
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
      final dx = (1.0 - t) * 0.065 * _direction;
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
    final dx = -t * 0.045 * _direction;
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
