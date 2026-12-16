import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Material 3 Expressive wavy slider inspired by Android 16.
///
/// Renders:
/// - An organic sine-wave active track on the left of the thumb with smooth
///   edge tapering and a clean breathing gap before the handle.
/// - A crisp vertical pill handle thumb (`5.5 × 30 dp`) with a subtle surface
///   halo for high contrast in Light, Dark, and AMOLED Pure Black themes.
/// - A straight tonal inactive track on the right with the signature Material 3
///   Expressive end-stop dot.
///
/// Built directly on Flutter's native [Slider] so touch targets, drag gestures,
/// value bubbles, semantics, and accessibility remain 100% native.
class ExpressiveWavySlider extends StatelessWidget {
  const ExpressiveWavySlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.activeColor,
    this.inactiveColor,
    this.divisions,
    this.label,
    this.waveAmplitude = 3.4,
    this.wavelength = 24.0,
  });

  final double value;
  final double min;
  final double max;
  final ValueChanged<double>? onChanged;
  final Color activeColor;
  final Color? inactiveColor;
  final int? divisions;
  final String? label;
  final double waveAmplitude;
  final double wavelength;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final resolvedInactive =
        inactiveColor ?? activeColor.withValues(alpha: 0.22);

    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 8,
        activeTrackColor: activeColor,
        inactiveTrackColor: resolvedInactive,
        thumbColor: activeColor,
        overlayColor: activeColor.withValues(alpha: 0.14),
        valueIndicatorColor: activeColor,
        valueIndicatorTextStyle:
            Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: ThemeData.estimateBrightnessForColor(activeColor) ==
                          Brightness.dark
                      ? Colors.white
                      : Colors.black,
                  fontWeight: FontWeight.w700,
                ),
        tickMarkShape: SliderTickMarkShape.noTickMark,
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
        thumbShape: _ExpressiveHandleThumbShape(
          outlineColor: scheme.surface,
        ),
        trackShape: _ExpressiveWavySliderTrackShape(
          waveAmplitude: waveAmplitude,
          wavelength: wavelength,
          stopDotColor: activeColor.withValues(alpha: 0.55),
        ),
      ),
      child: Slider(
        value: value.clamp(min, max),
        min: min,
        max: max,
        divisions: divisions,
        label: label,
        onChanged: onChanged,
      ),
    );
  }
}

/// Vertical rounded pill handle thumb matching Android 16 Material 3 Expressive.
class _ExpressiveHandleThumbShape extends SliderComponentShape {
  const _ExpressiveHandleThumbShape({
    required this.outlineColor,
  });

  final Color outlineColor;
  static const double _handleWidth = 5.5;
  static const double _handleHeight = 30.0;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size(_handleWidth + 4, _handleHeight);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final t = activationAnimation.value;
    // Slightly widen & elongate when the user actively drags the handle.
    final width = _handleWidth + (1.2 * t);
    final height = _handleHeight + (2.5 * t);
    final rect = Rect.fromCenter(center: center, width: width, height: height);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(width / 2));

    // Crisp surface outline halo so the handle stays sharp against both tracks.
    final haloRect =
        Rect.fromCenter(center: center, width: width + 3, height: height + 3);
    final haloRRect = RRect.fromRectAndRadius(
      haloRect,
      Radius.circular((width + 3) / 2),
    );
    canvas.drawRRect(
      haloRRect,
      Paint()
        ..color = outlineColor
        ..style = PaintingStyle.fill,
    );

    final thumbColor = sliderTheme.thumbColor ?? Colors.teal;
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = thumbColor
        ..style = PaintingStyle.fill,
    );
  }
}

/// Custom wavy track shape: sine wave on the active side, straight rounded
/// pill with an end-stop dot on the inactive side, and clean gaps around the
/// vertical handle thumb.
class _ExpressiveWavySliderTrackShape extends SliderTrackShape {
  const _ExpressiveWavySliderTrackShape({
    required this.waveAmplitude,
    required this.wavelength,
    required this.stopDotColor,
  });

  final double waveAmplitude;
  final double wavelength;
  final Color stopDotColor;

  static const double _thumbGap = 8.0;

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final trackHeight = sliderTheme.trackHeight ?? 8.0;
    const horizontalPadding = 12.0;
    final trackLeft = offset.dx + horizontalPadding;
    final trackTop = offset.dy + (parentBox.size.height - trackHeight) / 2;
    final trackWidth =
        math.max(0.0, parentBox.size.width - horizontalPadding * 2);
    return Rect.fromLTWH(trackLeft, trackTop, trackWidth, trackHeight);
  }

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
  }) {
    final rect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    if (rect.width <= 0) return;

    final canvas = context.canvas;
    final midY = rect.center.dy;
    final activeColor = sliderTheme.activeTrackColor ?? Colors.teal;
    final inactiveColor =
        sliderTheme.inactiveTrackColor ?? activeColor.withValues(alpha: 0.22);

    // 1. Active Material 3 Expressive wavy segment (left of thumb)
    final activeStartX = rect.left;
    final activeEndX = thumbCenter.dx - _thumbGap;
    if (activeEndX > activeStartX + 2) {
      final activePaint = Paint()
        ..color = activeColor
        ..strokeWidth = 4.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      final span = activeEndX - activeStartX;
      final segments = math.max(12, (span / 2.2).ceil());
      final path = Path();

      for (var i = 0; i <= segments; i++) {
        final frac = i / segments;
        final x = activeStartX + span * frac;

        // Smoothly taper amplitude at the very start & right before the thumb
        // so the wave meets both ends organically without jagged tips.
        final startFade = math.min(1.0, (x - activeStartX) / 10.0);
        final endFade = math.min(1.0, (activeEndX - x) / 10.0);
        final envelope = math.min(startFade, endFade);
        final y = midY +
            math.sin(((x - activeStartX) / wavelength) * 2 * math.pi) *
                waveAmplitude *
                envelope;

        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, activePaint);
    }

    // 2. Inactive straight rounded pill segment (right of thumb)
    final inactiveStartX = thumbCenter.dx + _thumbGap;
    final inactiveEndX = rect.right;
    if (inactiveEndX > inactiveStartX + 2) {
      final inactivePaint = Paint()
        ..color = inactiveColor
        ..strokeWidth = 5.4
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      canvas.drawLine(
        Offset(inactiveStartX, midY),
        Offset(inactiveEndX, midY),
        inactivePaint,
      );

      // Signature Material 3 Expressive end-stop indicator dot.
      if (inactiveEndX - inactiveStartX > 10) {
        canvas.drawCircle(
          Offset(inactiveEndX, midY),
          2.2,
          Paint()
            ..color = stopDotColor
            ..style = PaintingStyle.fill,
        );
      }
    }
  }
}
