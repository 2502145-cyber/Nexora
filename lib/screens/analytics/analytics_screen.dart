// 2026-12-24: both charts are now animated line graphs with a colour gradient
// (blue for Focus, violet for Routines). The line draws itself from left to right.
// Touch a point to see its value.
// 2026-12-25: the Focus graph now blends blue into green, and total focus time is shown.
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/motion.dart'; // 2026-12-19
import '../../models/routine.dart'; // 2026-12-19: durationText
import '../../providers/auth_provider.dart';
import '../../providers/pomodoro_provider.dart';
import '../../providers/routine_log_provider.dart'; // 2026-12-19
import '../../widgets/locked_feature_card.dart';
import '../../widgets/odometer.dart'; // 2026-12-19
import '../../widgets/routine_badge.dart'; // 2026-12-19

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final p = context.watch<PomodoroProvider>();
    final log = context.watch<RoutineLogProvider>(); // 2026-12-19
    if (auth.isGuest) {
      // 2026-12-22: now has the "Your progress" title, like the Plan tab has "Plan"
      return SafeArea(
          child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Your progress', style: heading),
                const LockedCard('Not available in Guest mode'), // 2026-11-21: new message
              ])));
    }
    final counts = p.last7().map((c) => c.toDouble()).toList();
    final top = counts.reduce((a, b) => a > b ? a : b);
    // 2026-12-19: active minutes per day from routines
    final mins = log.last7Seconds().map((s) => s / 60).toList();
    final topMin = mins.reduce((a, b) => a > b ? a : b);
    return SafeArea(
      child: ListView(padding: const EdgeInsets.all(20), children: [
        // 2026-12-20: const removed on the widgets below that use AppColors or heading (dark mode)
        Text('Your progress', style: heading),
        const SizedBox(height: 4),
        // 2026-12-19: the total rolls like an odometer when a session finishes (was a plain Text)
        Odometer(
            value: p.totalCount,
            suffix: ' Pomodoros completed in total',
            style: TextStyle(color: AppColors.muted)),
        // 2026-12-25: includes time kept after a reset
        Text('${durationText(p.focusSeconds)} focused in total',
            style: TextStyle(color: AppColors.muted)),
        const SizedBox(height: 16),
        // 2026-12-24: the Focus graph (2026-12-25: blue to green)
        Container(
          height: 270,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          decoration: cardBox(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Pomodoros, last 7 days', style: TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 12),
            Expanded(
              child: _LineGraph(
                values: counts,
                maxY: top < 4 ? 4 : top + 1,
                color: AppColors.blue,
                endColor: AppColors.done, // 2026-12-25
                label: (y) => '${y.round()} ${y.round() == 1 ? 'Pomodoro' : 'Pomodoros'}',
              ),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        // 2026-12-19: new card. What you did in routines: finished routines, active time, reps, and minutes per day.
        Container(
          padding: const EdgeInsets.all(16),
          decoration: cardBox(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const RoutineBadge(size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Routines',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                  Odometer(
                      value: log.finishedCount,
                      suffix: log.finishedCount == 1 ? ' routine completed' : ' routines completed',
                      style: TextStyle(color: AppColors.muted)),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            if (log.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                    child: Text('Finish a routine block and it shows up here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted))),
              )
            else ...[
              // the totals as small pills
              Wrap(spacing: 8, runSpacing: 8, children: [
                _Pill('${durationText(log.totalSeconds)} active'),
                _Pill('${log.totalReps} reps'),
              ]),
              const SizedBox(height: 16),
              Text('Active minutes, last 7 days',
                  style: TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 8),
              // 2026-12-24: the Routines graph (violet)
              SizedBox(
                height: 170,
                child: _LineGraph(
                  values: mins,
                  maxY: topMin < 10 ? 10 : topMin * 1.2,
                  color: AppColors.routine,
                  label: (y) => y > 0 && y < 1 ? 'Under 1 min' : '${y.round()} min',
                ),
              ),
            ],
          ]),
        ),
      ]),
    );
  }
}

// 2026-12-24: one animated line graph for seven days (oldest first, today last).
// The line fades from a soft shade to the full colour, and the area under it fades out downwards.
// It draws itself from left to right when the tab opens (this replaces the rising bars).
class _LineGraph extends StatelessWidget {
  const _LineGraph({
    required this.values,
    required this.maxY,
    required this.color,
    required this.label,
    this.endColor, // 2026-12-25
  });
  final List<double> values; // seven numbers, oldest day first
  final double maxY;
  final Color color; // the graph's own colour: blue for Focus, violet for Routines
  final Color? endColor; // 2026-12-25: if set, the graph blends from color (left) to this (right)
  final String Function(double) label; // the text in the pop-up when you touch a point

  @override
  Widget build(BuildContext context) {
    // a lighter shade of the same colour for the start of the line
    // 2026-12-25: with an end colour the line runs color -> endColor, without one soft -> color
    final from = endColor == null ? Color.lerp(color, Colors.white, 0.45)! : color;
    final to = endColor ?? color;
    final last = values.length - 1;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Motion.of(context, Motion.slow),
      curve: Motion.curve,
      builder: (context, grow, _) => ClipRect(
        clipper: _Reveal(grow),
        child: LineChart(
          duration: Duration.zero, // we animate it ourselves, so fl_chart must not add its own
          LineChartData(
            // a little room left and right, so the first and last dots are not cut at the edge
            minX: -0.3,
            maxX: last + 0.3,
            minY: 0,
            maxY: maxY,
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            titlesData: _titles(),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) => color,
                fitInsideHorizontally: true, // the pop-up stays inside the graph near the edges
                fitInsideVertically: true,
                getTooltipItems: (spots) => [
                  for (final s in spots)
                    LineTooltipItem(label(s.y),
                        const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: [for (var i = 0; i <= last; i++) FlSpot(i.toDouble(), values[i])],
                isCurved: true,
                curveSmoothness: 0.25,
                preventCurveOverShooting: true, // the curve never dips below zero
                barWidth: 3.5,
                isStrokeCapRound: true,
                gradient: LinearGradient(colors: [from, to]),
                // small hollow dots, and today's dot (the last one) is bigger and filled
                dotData: FlDotData(
                  show: true,
                  getDotPainter: (spot, percent, bar, index) {
                    // 2026-12-25: each dot takes the line's colour at that day
                    final dot = endColor == null ? color : Color.lerp(color, endColor, index / last)!;
                    return FlDotCirclePainter(
                      radius: index == last ? 6 : 4,
                      color: index == last ? dot : AppColors.surface,
                      strokeWidth: 2.5,
                      strokeColor: dot,
                    );
                  },
                ),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [to.withAlpha(90), color.withAlpha(0)], // 2026-12-25
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // the day letters under the graph (today's letter is bold)
  FlTitlesData _titles() => FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 32, // 2026-12-22: room for the letters, so they are not cut in half
            interval: 1,
            getTitlesWidget: (v, _) {
              // only the seven whole numbers get a letter (not the spare room at the edges)
              if (v != v.roundToDouble() || v < 0 || v > values.length - 1) {
                return const SizedBox.shrink();
              }
              final d = DateTime.now().subtract(Duration(days: values.length - 1 - v.toInt()));
              final today = v.toInt() == values.length - 1;
              return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('MTWTFSS'[d.weekday - 1],
                      style: TextStyle(
                          color: today ? AppColors.text : AppColors.muted,
                          fontWeight: today ? FontWeight.w700 : FontWeight.w400)));
            },
          ),
        ),
      );
}

// 2026-12-24: shows only the left part of the graph, growing to the right (so the line "draws itself").
// It reaches a little past the edges at the end, so the dots and the pop-up are never cut.
class _Reveal extends CustomClipper<Rect> {
  _Reveal(this.t);
  final double t; // 0 = nothing shown yet, 1 = all of it
  @override
  Rect getClip(Size size) => Rect.fromLTRB(
      -16, -16, t >= 1 ? size.width + 16 : size.width * t, size.height + 16);
  @override
  bool shouldReclip(_Reveal old) => old.t != t;
}

// 2026-12-19: a small violet pill with a number or a time in it
class _Pill extends StatelessWidget {
  const _Pill(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
            color: AppColors.routineTint, borderRadius: BorderRadius.circular(20)),
        child: Text(text,
            style: TextStyle(color: AppColors.routine, fontWeight: FontWeight.w600)),
      );
}