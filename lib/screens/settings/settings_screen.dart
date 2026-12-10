import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pomodoro_provider.dart';
import '../auth/auth_screen.dart';

// 2026-11-21: changed from StatelessWidget to StatefulWidget so sliders can hold a pending value
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  double? _focus; // 2026-11-21: pending focus slider value while dragging
  double? _rest; // 2026-11-21: pending break slider value while dragging

  // 2026-11-21: new popup asking before a running Pomodoro gets reset
  Future<bool> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change timer length?'),
        content: const Text('A Pomodoro is running. Changing the length will reset it.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Change and reset')),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _commit(PomodoroProvider p, {int? focus, int? rest}) async {
  // 2026-11-21: if the slider was released on the value it already had, do nothing (no popup, no reset)
  final unchanged =
      (focus != null && focus == p.focusMin) || (rest != null && rest == p.breakMin);
  if (unchanged) {
    setState(() { _focus = null; _rest = null; });
    return;
  }
  if (p.running && !await _confirmReset()) {
    if (mounted) setState(() { _focus = null; _rest = null; });
    return;
  }
  p.setDurations(focus: focus, rest: rest);
  if (mounted) setState(() { _focus = null; _rest = null; });
}

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PomodoroProvider>();
    final auth = context.watch<AuthProvider>();
    final focusValue = _focus ?? p.focusMin.toDouble(); // 2026-11-21
    final restValue = _rest ?? p.breakMin.toDouble(); // 2026-11-21
    return SafeArea(
      child: ListView(padding: const EdgeInsets.all(20), children: [
        const Text('Settings', style: heading),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: cardBox(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Focus length: ${focusValue.round()} min'), // 2026-11-21: shows the pending value
            Slider(
                value: focusValue,
                min: 5,
                max: 60,
                divisions: 11,
                onChanged: (v) => setState(() => _focus = v), // 2026-11-21: only moves the slider
                onChangeEnd: (v) => _commit(p, focus: v.round())), // 2026-11-21: apply/confirm on release
            Text('Break length: ${restValue.round()} min'),
            Slider(
                value: restValue,
                min: 1,
                max: 30,
                divisions: 29,
                onChanged: (v) => setState(() => _rest = v), // 2026-11-21
                onChangeEnd: (v) => _commit(p, rest: v.round())), // 2026-11-21
          ]),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: cardBox(),
          child: ListTile(
            leading: const Icon(Icons.logout),
            title: Text(auth.isGuest ? 'Exit guest mode' : 'Log out (${auth.current.username})'),
            onTap: () {
              auth.logout();
              Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                  (route) => false);
            },
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: cardBox(),
          child: const Text(
              'About Nexora\nFocus, tasks and progress in one calm place. All your data stays on your device.',
              style: TextStyle(color: AppColors.muted)),
        ),
      ]),
    );
  }
}