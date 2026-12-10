import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pomodoro_provider.dart';
import '../../widgets/locked_feature_card.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final p = context.watch<PomodoroProvider>();
    if (auth.isGuest) {
  return const SafeArea(
      child: Padding(
          padding: EdgeInsets.all(20),
          child: Align( // 2026-11-21: stops the card stretching to fill the whole screen
              alignment: Alignment.topCenter,
              child: LockedCard('Not available in Guest mode')))); // 2026-11-21: new message
}
    final counts = p.last7();
    final top = counts.reduce((a, b) => a > b ? a : b);
    return SafeArea(
      child: ListView(padding: const EdgeInsets.all(20), children: [
        const Text('Your progress', style: heading),
        const SizedBox(height: 4),
        Text('${p.totalCount} Pomodoros completed in total',
            style: const TextStyle(color: AppColors.muted)),
        const SizedBox(height: 16),
        Container(
          height: 260,
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
          decoration: cardBox(),
          child: BarChart(BarChartData(
            maxY: (top < 4 ? 4 : top + 1).toDouble(),
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (v, _) {
                    final d = DateTime.now().subtract(Duration(days: 6 - v.toInt()));
                    return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text('MTWTFSS'[d.weekday - 1],
                            style: const TextStyle(color: AppColors.muted)));
                  },
                ),
              ),
            ),
            barGroups: [
              for (var i = 0; i < 7; i++)
                BarChartGroupData(x: i, barRods: [
                  BarChartRodData(
                      toY: counts[i].toDouble(),
                      color: AppColors.blue,
                      width: 18,
                      borderRadius: BorderRadius.circular(6)),
                ]),
            ],
          )),
        ),
      ]),
    );
  }
}
