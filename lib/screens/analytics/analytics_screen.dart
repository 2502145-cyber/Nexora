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
    final counts = p.last7();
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
        const SizedBox(height: 16),
        Container(
          height: 260,
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
          decoration: cardBox(),
          // 2026-12-19: the bars rise from zero when the tab opens. Only the height is animated:
          // maxY stays fixed from the real values, so the axis does not jump while they grow.
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: Motion.of(context, Motion.slow),
            curve: Motion.curve,
            builder: (context, grow, _) => BarChart(
              duration: Duration.zero, // 2026-12-19: we animate it ourselves, so fl_chart must not add its own
              BarChartData(
                maxY: (top < 4 ? 4 : top + 1).toDouble(),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: _titles(),
                barGroups: [
                  for (var i = 0; i < 7; i++)
                    BarChartGroupData(x: i, barRods: [
                      BarChartRodData(
                          toY: counts[i] * grow, // 2026-12-19: was counts[i].toDouble()
                          color: AppColors.blue,
                          width: 18,
                          borderRadius: BorderRadius.circular(6)),
                    ]),
                ],
              ),
            ),
          ),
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
              SizedBox(
                height: 170,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: Motion.of(context, Motion.slow),
                  curve: Motion.curve,
                  builder: (context, grow, _) => BarChart(
                    duration: Duration.zero,
                    BarChartData(
                      maxY: topMin < 10 ? 10 : topMin * 1.2,
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      titlesData: _titles(),
                      barGroups: [
                        for (var i = 0; i < 7; i++)
                          BarChartGroupData(x: i, barRods: [
                            BarChartRodData(
                                toY: mins[i] * grow,
                                color: AppColors.routine,
                                width: 18,
                                borderRadius: BorderRadius.circular(6)),
                          ]),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ]),
        ),
      ]),
    );
  }

  // 2026-12-19: the day letters under the bars, shared by both charts (was written out in the chart)
  FlTitlesData _titles() => FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 32, // 2026-12-22: was the default 22, which cut the day letters in half
            getTitlesWidget: (v, _) {
              final d = DateTime.now().subtract(Duration(days: 6 - v.toInt()));
              return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('MTWTFSS'[d.weekday - 1],
                      style: TextStyle(color: AppColors.muted)));
            },
          ),
        ),
      );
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