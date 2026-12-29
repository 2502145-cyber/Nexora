import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart'; // 2026-12-20
import '../../core/utils/routine_launch.dart'; // 2026-12-20
import '../../core/utils/tab_nav.dart'; // 2026-12-20
import '../../providers/auth_provider.dart'; // 2026-12-20
import '../../providers/routine_provider.dart'; // 2026-12-20
import '../../providers/routine_run_provider.dart'; // 2026-12-20
import '../plan/routine_run_screen.dart'; // 2026-12-20
import '../analytics/analytics_screen.dart';
import '../plan/plan_screen.dart'; // 2026-12-19
import '../pomodoro/pomodoro_screen.dart';
import '../settings/settings_screen.dart';
import '../todo/todo_screen.dart';
import '../dayplan/day_plan_pull.dart'; // 2026-12-28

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
  // 2026-12-20: it is back, but only for the links on the Today card ("carried over", "+2 more")
  @override
  void initState() {
    super.initState();
    TabNav.request.addListener(_goToRequestedTab);
    RoutineLaunch.request.addListener(_openPendingRoutine); // 2026-12-20
    // 2026-12-20: a notification tap that started the app is waiting for us
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _openPendingRoutine();
    });
  }

  // 2026-12-20: a routine notification was tapped. Opens that routine but does not start it.
  void _openPendingRoutine() {
    final id = RoutineLaunch.pending;
    if (id == null || !mounted) return;
    if (ModalRoute.of(context)?.isCurrent == false) return; // a screen is already open on top
    RoutineLaunch.pending = null;
    if (!context.read<AuthProvider>().canUseRoutines) return;
    final list = context.read<RoutineProvider>().list;
    final i = list.indexWhere((r) => r.id == id);
    if (i < 0) return; // the routine was deleted
    final r = list[i];
    final run = context.read<RoutineRunProvider>();
    final underWay = run.started && !run.finished;
    if (underWay && run.routine?.id != r.id) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('End the current routine first.')));
      return;
    }
    if (!underWay) run.load(r);
    Navigator.push(context, MaterialPageRoute(builder: (_) => const RoutineRunScreen()));
  }

  void _goToRequestedTab() => _pages.animateToPage(TabNav.target,
      duration: const Duration(milliseconds: 250), curve: Curves.easeOut);

  @override
  void dispose() {
    TabNav.request.removeListener(_goToRequestedTab);
    RoutineLaunch.request.removeListener(_openPendingRoutine); // 2026-12-20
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
              PomodoroScreen(), // 2026-12-29: Day Plan opens from To Do only
              DayPlanPull(followsPicker: true, child: TodoScreen()), // 2026-12-29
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