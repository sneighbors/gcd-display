import 'dart:math';
import 'package:flutter/material.dart';

class SpeedGauge extends StatelessWidget {
  final double speedMph;
  final double maxMph;
  final String heading;

  const SpeedGauge({
    super.key,
    required this.speedMph,
    required this.maxMph,
    required this.heading,
  });

  @override
  Widget build(BuildContext context) {
    final fraction = (speedMph / maxMph).clamp(0.0, 1.0);
    final size = MediaQuery.of(context).size.shortestSide * 0.55;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GaugePainter(fraction: fraction),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 16),
              Text(
                speedMph.toStringAsFixed(0),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 64,
                  fontWeight: FontWeight.w300,
                  height: 1,
                ),
              ),
              const Text(
                'mph',
                style: TextStyle(
                    color: Colors.white38,
                    fontSize: 16,
                    letterSpacing: 2),
              ),
              const SizedBox(height: 6),
              Text(
                heading,
                style: const TextStyle(
                    color: Color(0xFF00C8FF),
                    fontSize: 14,
                    letterSpacing: 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double fraction;
  _GaugePainter({required this.fraction});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = min(cx, cy) - 10;
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: radius);

    // Arc spans 240° starting at 150° (bottom-left clockwise to bottom-right)
    const startAngle = 150 * pi / 180;
    const sweepFull  = 240 * pi / 180;

    // Track background
    canvas.drawArc(
      rect,
      startAngle,
      sweepFull,
      false,
      Paint()
        ..color = const Color(0xFF21262D)
        ..strokeWidth = 14
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    // Active arc — color shifts green → yellow → red with speed
    final arcColor = fraction < 0.5
        ? Color.lerp(
            const Color(0xFF00E676), const Color(0xFFFFD740), fraction * 2)!
        : Color.lerp(
            const Color(0xFFFFD740), Colors.redAccent, (fraction - 0.5) * 2)!;

    if (fraction > 0) {
      canvas.drawArc(
        rect,
        startAngle,
        sweepFull * fraction,
        false,
        Paint()
          ..color = arcColor
          ..strokeWidth = 14
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }

    // Tick marks at 0, 5, 10 … maxMph
    final tickPaint = Paint()
      ..color = Colors.white24
      ..strokeWidth = 2;
    const maxTick = 35;
    for (int v = 0; v <= maxTick; v += 5) {
      final angle = startAngle + sweepFull * (v / maxTick);
      final innerR = radius - 22.0;
      final outerR = radius - 10.0;
      canvas.drawLine(
        Offset(cx + innerR * cos(angle), cy + innerR * sin(angle)),
        Offset(cx + outerR * cos(angle), cy + outerR * sin(angle)),
        tickPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) => old.fraction != fraction;
}
