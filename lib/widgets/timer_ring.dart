import 'dart:math' as math; // 2026-12-14
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/motion.dart'; // 2026-12-19

// 2026-12-19: now a StatefulWidget, because the finish pulse needs its own AnimationController
class TimerRing extends StatefulWidget {
  const TimerRing({
    super.key,
    required this.progress,
    required this.colors, // 2026-12-14: two colours for a gradient along the ring
    required this.child,
    this.finishedCount = 0, // 2026-12-19: total finished sessions; the ring pulses when it goes up by one
    this.size = 280, // 2026-12-14: bigger (was 250)
  });
  final double progress;
  final List<Color> colors;
  final Widget child;
  final int finishedCount;
  final double size;

  @override
  State<TimerRing> createState() => _TimerRingState();
}

class _TimerRingState extends State<TimerRing> with SingleTickerProviderStateMixin {
  // 2026-12-19: explicit animation: one gentle pulse when a focus session finishes
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.04).chain(CurveTween(curve: Curves.easeOut)),
        weight: 40),
    TweenSequenceItem(
        tween: Tween<double>(begin: 1.04, end: 1.0).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 60),
  ]).animate(_pulse);

  @override
  void didUpdateWidget(TimerRing old) {
    super.didUpdateWidget(old);
    // exactly +1 means a session just finished (a bigger jump would be an account change)
    if (widget.finishedCount == old.finishedCount + 1 && !Motion.reduced(context)) {
      _pulse.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
        scale: _scale,
        // the ring glides to each new value instead of jumping once a second
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: widget.progress),
          duration: Motion.of(context, const Duration(milliseconds: 900)),
          builder: (context, value, _) =>
              // 2026-12-19: the two ring colours blend to the new ones when Focus <-> Break
              TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: widget.colors[0]),
            duration: Motion.of(context, Motion.slow),
            builder: (context, c0, _) => TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: widget.colors[1]),
              duration: Motion.of(context, Motion.slow),
              builder: (context, c1, _) => SizedBox(
                width: widget.size,
                height: widget.size,
                child: CustomPaint(
                  // 2026-12-20: AppColors.dark is passed in, so the track repaints when the theme changes
                  painter: _Ring(
                      value, [c0 ?? widget.colors[0], c1 ?? widget.colors[1]], AppColors.dark),
                  child: Center(child: widget.child),
                ),
              ),
            ),
          ),
        ),
      );
}

class _Ring extends CustomPainter {
  _Ring(this.p, this.colors, this.dark);
  final double p;
  final List<Color> colors;
  final bool dark; // 2026-12-20

  @override
  void paint(Canvas canvas, Size s) {
    const stroke = 16.0; // 2026-12-14: was 14
    const inset = stroke / 2 + 2;
    final r = Rect.fromLTWH(inset, inset, s.width - inset * 2, s.height - inset * 2);

    // the pale track behind the progress
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = AppColors.skyTint;
    canvas.drawArc(r, 0, math.pi * 2, false, track);
    if (p <= 0) return;

    // 2026-12-14: the progress arc fades from the first colour to the second around the ring.
    // GradientRotation turns the start from 3 o'clock to 12 o'clock, where the arc begins.
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        colors: colors,
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(r);
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * p, false, arc);
  }

  @override
  bool shouldRepaint(_Ring o) =>
      o.dark != dark || // 2026-12-20: the theme changed
      o.p != p ||
      o.colors[0] != colors[0] ||
      o.colors[1] != colors[1]; // 2026-12-19: colours now animate
}