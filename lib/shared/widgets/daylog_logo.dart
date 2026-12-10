import 'package:flutter/material.dart';

/// Vector-crisp in-app Daylog emblem matching the Android adaptive launcher icon.
class DaylogLogo extends StatelessWidget {
  const DaylogLogo({
    super.key,
    this.size = 72,
    this.useThemeColors = true,
  });

  final double size;
  final bool useThemeColors;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bgStart = useThemeColors ? scheme.primary : const Color(0xFF357F6A);
    final bgEnd = useThemeColors
        ? Color.lerp(scheme.primary, scheme.onPrimaryContainer, 0.22)!
        : const Color(0xFF215546);
    final pageColor =
        useThemeColors ? scheme.onPrimary : const Color(0xFFF4FAF7);
    final accentColor = useThemeColors
        ? scheme.tertiaryContainer
        : const Color(0xFF5EB89C);
    final primaryMark =
        useThemeColors ? scheme.primary : const Color(0xFF2B6A58);

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DaylogLogoPainter(
          bgStart: bgStart,
          bgEnd: bgEnd,
          pageColor: pageColor,
          accentColor: accentColor,
          primaryMark: primaryMark,
        ),
      ),
    );
  }
}

class _DaylogLogoPainter extends CustomPainter {
  const _DaylogLogoPainter({
    required this.bgStart,
    required this.bgEnd,
    required this.pageColor,
    required this.accentColor,
    required this.primaryMark,
  });

  final Color bgStart;
  final Color bgEnd;
  final Color pageColor;
  final Color accentColor;
  final Color primaryMark;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final rect = Offset.zero & size;
    final bgRRect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(s * 0.26),
    );

    final bgPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.32, -0.44),
        radius: 1.15,
        colors: [bgStart, bgEnd],
      ).createShader(rect);

    canvas.drawRRect(bgRRect, bgPaint);

    // Map 108x108 adaptive viewport safe zone (18..90 -> 0..s)
    double p(double v) => ((v - 18.0) / 72.0) * s;

    // Back layered sheet
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(p(30), p(33), p(80), p(81)),
        Radius.circular(s * 0.10),
      ),
      Paint()..color = pageColor.withValues(alpha: 0.26),
    );

    // Primary rounded journal page
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(p(26), p(27), p(74), p(79)),
        Radius.circular(s * 0.11),
      ),
      Paint()..color = pageColor,
    );

    // Sun / daily check-in circle
    canvas.drawCircle(
      Offset(p(43), p(43)),
      (6.5 / 72.0) * s,
      Paint()..color = primaryMark,
    );

    // Accent dot
    canvas.drawCircle(
      Offset(p(59), p(43)),
      (3.5 / 72.0) * s,
      Paint()..color = accentColor,
    );

    // Journal line 1
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(p(36), p(56), p(64), p(61)),
        Radius.circular((2.5 / 72.0) * s),
      ),
      Paint()..color = primaryMark.withValues(alpha: 0.85),
    );

    // Journal line 2
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(p(36), p(65.5), p(56), p(70.5)),
        Radius.circular((2.5 / 72.0) * s),
      ),
      Paint()..color = accentColor,
    );
  }

  @override
  bool shouldRepaint(covariant _DaylogLogoPainter oldDelegate) {
    return bgStart != oldDelegate.bgStart ||
        bgEnd != oldDelegate.bgEnd ||
        pageColor != oldDelegate.pageColor ||
        accentColor != oldDelegate.accentColor ||
        primaryMark != oldDelegate.primaryMark;
  }
}
