import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../analytics/analytics_screen.dart';
import '../plan/plan_screen.dart'; // 2026-12-19
import '../pomodoro/pomodoro_screen.dart';
import '../settings/settings_screen.dart';
import '../todo/todo_screen.dart';
import '../../core/utils/tab_nav.dart'; // 2026-12-20

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final _pages = PageController();
  int _index = 0;
  DateTime? _lastBack;

  // 2026-11-22: removed the tab-switch listener (the play button no longer jumps tabs)
   // 2026-11-22: removed the tab-switch listener (the play button no longer jumps tabs)
  // 2026-12-20: it is back, but only for the links on the Today card ("carried over", "+2 more")
  @override
  void initState() {
    super.initState();
    TabNav.request.addListener(_goToRequestedTab);
  }

  void _goToRequestedTab() => _pages.animateToPage(TabNav.target,
      duration: const Duration(milliseconds: 250), curve: Curves.easeOut);

  @override
  void dispose() {
    TabNav.request.removeListener(_goToRequestedTab);
    _pages.dispose();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          final now = DateTime.now();
          if (_lastBack != null && now.difference(_lastBack!) < const Duration(seconds: 2)) {
            SystemNavigator.pop();
          } else {
            _lastBack = now;
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('Go back again to exit')));
          }
        },
        child: Scaffold(
          body: PageView(
            controller: _pages,
            onPageChanged: (i) => setState(() => _index = i),
            // 2026-12-19: Plan is the third tab. The order here must match the destinations below.
            children: const [
              PomodoroScreen(),
              TodoScreen(),
              PlanScreen(),
              AnalyticsScreen(),
              SettingsScreen(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => _pages.animateToPage(i,
                duration: const Duration(milliseconds: 250), curve: Curves.easeOut),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.timer_outlined), label: 'Focus'),
              NavigationDestination(icon: Icon(Icons.check_circle_outline), label: 'To Do'),
              NavigationDestination(icon: Icon(Icons.layers_outlined), label: 'Plan'), // 2026-12-19
              NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Progress'),
              NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
            ],
          ),
        ),
      );
}