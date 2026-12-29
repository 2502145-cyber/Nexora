// 2026-12-28: new file. Wraps a tab so it can open Day Plan.
// 2026-12-29: now swipe UP (or tap the handle at the bottom), on both Focus and To Do.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import 'day_plan_screen.dart';

class DayPlanPull extends StatefulWidget {
  const DayPlanPull({super.key, required this.child, this.followsPicker = false});
  final Widget child;
  final bool followsPicker; // To Do: open on the day picked in its week row

  static DateTime? viewing; // set by To Do

  @override
  State<DayPlanPull> createState() => _DayPlanPullState();
}

class _DayPlanPullState extends State<DayPlanPull> {
  double _pulled = 0;
  bool _open = false; // stops it opening twice

  Future<void> _show() async {
    if (_open) return;
    _open = true;
    _pulled = 0;
    await Navigator.push(context,
        DayPlanScreen.route(context, widget.followsPicker ? DayPlanPull.viewing : null));
    _open = false;
  }

  void _swiped(DragEndDetails d) {
    if ((d.primaryVelocity ?? 0) < -300) _show();
  }

  @override
  Widget build(BuildContext context) {
    if (!context.watch<AuthProvider>().canUseDeadlines) return widget.child;
    return Column(children: [
      Expanded(
        // two ways to catch the swipe: when the screen fits, and when it can scroll
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onVerticalDragEnd: _swiped,
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n is ScrollStartNotification) _pulled = 0;
              if (n is OverscrollNotification &&
                  n.metrics.axis == Axis.vertical &&
                  n.dragDetails != null &&
                  n.overscroll > 0) {
                _pulled += n.overscroll;
                if (_pulled > 60) _show();
              }
              return false;
            },
            child: widget.child,
          ),
        ),
      ),
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _show,
        onVerticalDragEnd: _swiped,
        child: SizedBox(
          height: 36,
          width: double.infinity,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.keyboard_arrow_up_rounded, color: AppColors.muted),
            Text('Day Plan', style: TextStyle(color: AppColors.muted, fontSize: 13)),
          ]),
        ),
      ),
    ]);
  }
}