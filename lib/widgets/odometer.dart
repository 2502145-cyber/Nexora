// 2026-12-19: new file. A number that rolls to its new value (like an odometer).
// Used for the small counters: "Today: 3 Pomodoros", "2 left", the Progress total.
import 'package:flutter/material.dart';
import '../core/utils/motion.dart';

class Odometer extends StatefulWidget {
  const Odometer({
    super.key,
    required this.value,
    required this.style,
    this.prefix = '', // text before the number, e.g. 'Today: '
    this.suffix = '', // text after the number, e.g. ' left'
  });
  final int value;
  final TextStyle style;
  final String prefix;
  final String suffix;

  @override
  State<Odometer> createState() => _OdometerState();
}

class _OdometerState extends State<Odometer> {
  double _dir = 1; // 1 = the number went up, -1 = it went down

  @override
  void didUpdateWidget(Odometer old) {
    super.didUpdateWidget(old);
    if (widget.value != old.value) _dir = widget.value > old.value ? 1 : -1;
  }

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        if (widget.prefix.isNotEmpty) Text(widget.prefix, style: widget.style),
        AnimatedSwitcher(
          duration: Motion.of(context),
          switchInCurve: Motion.curve,
          switchOutCurve: Motion.curve,
          transitionBuilder: (child, animation) {
            // The new number slides in from below (or above if it went down)
            // while the old one slides away the other way. ClipRect hides the part outside the box.
            final incoming = child.key == ValueKey<int>(widget.value);
            final from = Offset(0, (incoming ? 0.7 : -0.7) * _dir);
            return ClipRect(
              child: FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(begin: from, end: Offset.zero).animate(animation),
                  child: child,
                ),
              ),
            );
          },
          child: Text('${widget.value}', key: ValueKey<int>(widget.value), style: widget.style),
        ),
        if (widget.suffix.isNotEmpty) Text(widget.suffix, style: widget.style),
      ]);
}