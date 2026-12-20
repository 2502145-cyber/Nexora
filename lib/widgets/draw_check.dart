// 2026-12-19: new file. The round tick: the circle fills, then the tick draws itself.
// This is an explicit animation (we own the AnimationController).
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/motion.dart';

class DrawCheck extends StatefulWidget {
  const DrawCheck({
    super.key,
    required this.done,
    this.size = 28,
    this.playOnStart = false, // true = draw the tick when the widget first appears
  });
  final bool done;
  final double size;
  final bool playOnStart;

  @override
  State<DrawCheck> createState() => _DrawCheckState();
}

class _DrawCheckState extends State<DrawCheck> with SingleTickerProviderStateMixin {
  // 0 = empty circle, 1 = filled circle with the full tick
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
    reverseDuration: const Duration(milliseconds: 200),
    value: (widget.done && !widget.playOnStart) ? 1 : 0,
  );

  @override
  void initState() {
    super.initState();
    if (widget.done && widget.playOnStart) {
      // wait one frame so the context can be read for the reduce-motion setting
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (Motion.reduced(context)) {
          _c.value = 1;
        } else {
          _c.forward();
        }
      });
    }
  }

  @override
  void didUpdateWidget(DrawCheck old) {
    super.didUpdateWidget(old);
    if (old.done == widget.done) return;
    if (Motion.reduced(context)) {
      _c.value = widget.done ? 1 : 0;
    } else if (widget.done) {
      _c.forward();
    } else {
      _c.reverse();
    }
  }

  @override
  void dispose() {
    _c.dispose(); // always free a controller we created
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          size: Size.square(widget.size),
          // 2026-12-20: dark is passed in, so the tick circle repaints when the theme changes
          painter: _CheckPainter(_c.value, AppColors.dark),
        ),
      );
}

class _CheckPainter extends CustomPainter {
  _CheckPainter(this.t, this.dark);
  final double t; // 0 to 1
  final bool dark; // 2026-12-20

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 1;

    // First half: the circle fills with green and its outline turns green
    final fill = Curves.easeOut.transform(math.min(1.0, t / 0.5));
    canvas.drawCircle(
        center, radius, Paint()..color = AppColors.done.withAlpha((255 * fill).round()));
    canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Color.lerp(AppColors.outline, AppColors.done, fill)!);

    // Second part: the tick draws itself from its left end to its right end
    final draw = Curves.easeOut.transform(math.max(0.0, math.min(1.0, (t - 0.3) / 0.7)));
    if (draw <= 0) return;
    final path = Path()
      ..moveTo(size.width * 0.27, size.height * 0.52)
      ..lineTo(size.width * 0.43, size.height * 0.68)
      ..lineTo(size.width * 0.74, size.height * 0.34);
    final tick = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white;
    for (final m in path.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * draw), tick);
    }
  }

  @override
  bool shouldRepaint(_CheckPainter o) => o.t != t || o.dark != dark; // 2026-12-20: or the theme changed
}