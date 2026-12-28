// 2026-12-28: new file. Makes a card slide from its old place to its new one when a list re-sorts.
// Use: call memory.capture() just before the change, and wrap every card in Glide with a stable id.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../core/utils/motion.dart';

// Remembers where each card was on screen
class GlideMemory {
  final Map<String, BuildContext> _cards = {};
  final Map<String, double> _from = {};

  void capture() {
    _from.clear();
    _cards.forEach((id, context) {
      final box = context.findRenderObject();
      if (box is RenderBox && box.attached && box.hasSize) {
        _from[id] = box.localToGlobal(Offset.zero).dy;
      }
    });
    // forget the old places after the next frame, so they cannot be used twice
    WidgetsBinding.instance.addPostFrameCallback((_) => _from.clear());
  }
}

class Glide extends StatefulWidget {
  const Glide({super.key, required this.id, required this.memory, required this.child});
  final String id;
  final GlideMemory memory;
  final Widget child;

  @override
  State<Glide> createState() => _GlideState();
}

class _GlideState extends State<Glide> with SingleTickerProviderStateMixin {
  late final AnimationController _move = AnimationController(vsync: this, value: 1);
  double? _from; // where the card was before the list changed
  int _run = 0; // goes up for every new slide

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.memory._cards[widget.id] = context;
    _start();
  }

  @override
  void didUpdateWidget(Glide old) {
    super.didUpdateWidget(old);
    widget.memory._cards[widget.id] = context;
    _start();
  }

  void _start() {
    final from = widget.memory._from.remove(widget.id);
    if (from == null) return;
    _from = from;
    _run++;
    _move.duration = Motion.of(context); // zero when "reduce motion" is on
    _move.forward(from: 0);
  }

  @override
  void dispose() {
    if (widget.memory._cards[widget.id] == context) widget.memory._cards.remove(widget.id);
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _Shift(from: _from, run: _run, move: _move, child: widget.child);
}

// Draws the card shifted towards its old place, less and less until it arrives
class _Shift extends SingleChildRenderObjectWidget {
  const _Shift({required this.from, required this.run, required this.move, super.child});
  final double? from;
  final int run;
  final Animation<double> move;

  @override
  _RenderShift createRenderObject(BuildContext context) => _RenderShift(from, run, move);

  @override
  void updateRenderObject(BuildContext context, _RenderShift box) => box.update(from, run);
}

class _RenderShift extends RenderProxyBox {
  _RenderShift(this._from, this._run, this._move);
  double? _from;
  int _run;
  final Animation<double> _move;
  double? _distance; // worked out the first time it paints in the new place

  void update(double? from, int run) {
    if (run == _run) return;
    _from = from;
    _run = run;
    _distance = null;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _move.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _move.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final box = child;
    if (box == null) return;
    var dy = 0.0;
    final from = _from;
    if (from != null && _move.value < 1) {
      final distance = _distance ??= from - localToGlobal(Offset.zero).dy;
      dy = distance * (1 - Motion.curve.transform(_move.value));
    }
    context.paintChild(box, offset + Offset(0, dy));
  }
}