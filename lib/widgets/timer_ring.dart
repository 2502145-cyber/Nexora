import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

class TimerRing extends StatelessWidget {
  const TimerRing({super.key, required this.progress, required this.color, required this.child});
  final double progress;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 250,
        height: 250,
        child: CustomPaint(painter: _Ring(progress, color), child: Center(child: child)),
      );
}

class _Ring extends CustomPainter {
  _Ring(this.p, this.c);
  final double p;
  final Color c;

  @override
  void paint(Canvas canvas, Size s) {
    final r = Rect.fromLTWH(10, 10, s.width - 20, s.height - 20);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, 6.2832, false, paint..color = AppColors.skyTint);
    canvas.drawArc(r, -1.5708, 6.2832 * p, false, paint..color = c);
  }

  @override
  bool shouldRepaint(_Ring o) => o.p != p || o.c != c;
}
