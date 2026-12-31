// 2026-12-20: Appearance card (System/Light/Dark) and the Reminders card (deadlines and routines).
// 2026-12-22: the two test buttons now tell you what happened, and why if it failed.
// 2026-12-28: accounts get a "Change password" row above Log out.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/messenger.dart'; // 2026-12-22: for the test result message
import '../../providers/auth_provider.dart';
import '../../providers/pomodoro_provider.dart';
import '../../providers/reminder_provider.dart'; // 2026-12-20
import '../../providers/theme_provider.dart'; // 2026-12-20
import '../auth/auth_screen.dart';
import 'change_password_screen.dart'; // 2026-12-28

// 2026-11-21: changed from StatelessWidget to StatefulWidget so sliders can hold a pending value
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  double? _focus; // 2026-11-21: pending focus slider value while dragging
  double? _rest; // 2026-11-21: pending break slider value while dragging
  double? _lead; // 2026-12-20: pending "remind me" slider value while dragging

  // 2026-12-22: shows the result of a notification test (error = the reason it failed)
  void _say(String? error, String ok) {
    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          duration: Duration(seconds: error == null ? 4 : 10),
          content: Text(error == null ? ok : 'Could not send: $error')));
  }

  // 2026-11-21: new popup asking before a running Pomodoro gets reset
  // 2026-12-25: also asks when paused, and says the worked time is kept
  Future<bool> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        // 2026-12-14: rounder dialog (2026-12-20: surface colour, so it follows dark mode)
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Change timer length?'),
        content: const Text(
            'This session will start over. Focus minutes already worked stay in Progress.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true), child: const Text('Change and reset')),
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
      setState(() {
        _focus = null;
        _rest = null;
      });
      return;
    }
    // 2026-12-25: only ask if the current session would restart
    final restarts = p.isFocus ? focus != null : rest != null;
    if (restarts && p.underWay && !await _confirmReset()) {
      if (mounted) {
        setState(() {
          _focus = null;
          _rest = null;
        });
      }
      return;
    }
    p.setDurations(focus: focus, rest: rest);
    if (mounted) {
      setState(() {
        _focus = null;
        _rest = null;
      });
    }
  }
    // 2026-12-31: asks first, and keeps the Focus minutes already worked
  Future<void> _logout(AuthProvider auth, PomodoroProvider p) async {
    if (!auth.isGuest || p.underWay) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(auth.isGuest ? 'Exit guest mode?' : 'Log out?'),
          content: Text(auth.isGuest
              ? 'Your timer will stop. Minutes already worked are kept.'
              : 'Reminders stop until you log in again. A running timer or routine will end, and time worked is kept.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(auth.isGuest ? 'Exit' : 'Log out')),
          ],
        ),
      );
      if (ok != true) return;
    }
    if (!mounted) return;
    p.reset(); // saves the minutes while this account is still the current one
    auth.logout();
    Navigator.pushAndRemoveUntil(
        context, MaterialPageRoute(builder: (_) => const AuthScreen()), (route) => false);
  }
  // 2026-12-14: a label on the left and the current value in a mint pill on the right
  Widget _valueRow(String label, String value) => Row(children: [
        Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
              color: AppColors.mint, borderRadius: BorderRadius.circular(20)),
          child: Text(value,
              style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PomodoroProvider>();
    final auth = context.watch<AuthProvider>();
    final rem = context.watch<ReminderProvider>(); // 2026-12-20
    final theme = context.watch<ThemeProvider>(); // 2026-12-20
    final leadValue = _lead ?? rem.leadMin.toDouble(); // 2026-12-20
    final focusValue = _focus ?? p.focusMin.toDouble(); // 2026-11-21
    final restValue = _rest ?? p.breakMin.toDouble(); // 2026-11-21
    // 2026-12-14: who is signed in, for the card at the top
    final name = auth.isGuest
        ? 'Guest'
        : (auth.current.fullName.isEmpty ? auth.current.username : auth.current.fullName);
    return SafeArea(
      child: ListView(padding: const EdgeInsets.all(20), children: [
        Text('Settings', style: heading),
        const SizedBox(height: 16),

        // 2026-12-14: new profile card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: cardBox(),
          child: Row(children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.mint,
              child: Text(name[0].toUpperCase(),
                  style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                      color: AppColors.primary)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                Text(auth.isGuest ? 'Your data stays on this device' : '@${auth.current.username}',
                    style: TextStyle(color: AppColors.muted)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: cardBox(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _valueRow('Focus length', '${focusValue.round()} min'), // 2026-11-21: shows the pending value
            Slider(
                value: focusValue,
                min: 5,
                max: 60,
                divisions: 11,
                onChanged: (v) => setState(() => _focus = v), // 2026-11-21: only moves the slider
                onChangeEnd: (v) => _commit(p, focus: v.round())), // 2026-11-21: apply/confirm on release
            const SizedBox(height: 8),
            _valueRow('Break length', '${restValue.round()} min'),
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
        // 2026-12-25: Focus mode (off) or Relaxed mode (on)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: cardBox(),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Relaxed mode', style: TextStyle(fontWeight: FontWeight.w600)),
                Text(p.relaxed ? 'Reset button on the Focus tab' : 'Focus mode: Start and Pause only',
                    style: TextStyle(color: AppColors.muted, fontSize: 12)),
              ]),
            ),
            Switch(value: p.relaxed, onChanged: p.setRelaxed),
          ]),
        ),
        const SizedBox(height: 12),
        // 2026-12-20: light, dark, or follow the phone
        Container(
          padding: const EdgeInsets.all(16),
          decoration: cardBox(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Appearance', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: ThemeMode.system, label: Text('System')),
                  ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                ],
                selected: {theme.mode},
                onSelectionChanged: (s) => theme.setMode(s.first),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        // 2026-12-20: reminders for deadlines and routines. Accounts only.
        Container(
          padding: const EdgeInsets.all(16),
          decoration: cardBox(),
          child: !auth.canUseDeadlines
              ? Row(children: [
                  Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.muted),
                  SizedBox(width: 10),
                  Expanded(
                      child: Text('Reminders · Not available in Guest mode',
                          style: TextStyle(color: AppColors.muted))),
                ])
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Expanded(
                        child: Text('Reminders', // 2026-12-20: was "Deadline reminders"
                            style: TextStyle(fontWeight: FontWeight.w600))),
                    Switch(value: rem.enabled, onChanged: rem.setEnabled),
                  ]),
                  if (rem.enabled) ...[
                    const SizedBox(height: 8),
                    _valueRow('Remind me',
                        leadValue == 0 ? 'At the time' : '${ReminderProvider.leadText(leadValue.round())} before'),
                    Slider(
                        value: leadValue,
                        min: 0,
                        max: 120,
                        divisions: 24, // steps of 5 minutes
                        onChanged: (v) => setState(() => _lead = v),
                        onChangeEnd: (v) async {
                          await rem.setLead(v.round());
                          if (mounted) setState(() => _lead = null);
                        }),
                    Text(
                        'For deadlines with a time. Day-only deadlines remind you at 8:00 AM. Routines remind you at the time you set in Plan.', // 2026-12-20
                        style: TextStyle(color: AppColors.muted, fontSize: 12)),
                    if (rem.blocked)
                      Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                              'Notifications are blocked. Turn them on for Nexora in your phone\'s settings.',
                              style: TextStyle(color: AppColors.danger, fontSize: 12))),
                    // 2026-12-22: both tests now tell you what happened, and why if it failed
                    Wrap(spacing: 8, children: [
                      TextButton(
                          onPressed: () async =>
                              _say(await rem.sendTest(), 'Test sent. Did it appear?'),
                          child: const Text('Send a test notification')),
                      TextButton(
                          onPressed: () async => _say(await rem.sendTestInOneMinute(),
                              'Set for 1 minute from now. Close the app and wait.'),
                          child: const Text('Test in 1 minute')),
                    ]),
                  ],
                ]),
        ),
        const SizedBox(height: 12),
        // 2026-12-28: change password (a Guest has no password, so the row is not shown)
        if (!auth.isGuest) ...[
          Container(
            decoration: cardBox(),
            child: ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
              leading: const Icon(Icons.key_rounded),
              title: const Text('Change password'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const ChangePasswordScreen())),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Container(
          decoration: cardBox(),
          child: ListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)), // 2026-12-14: tap ripple follows the card
            leading: const Icon(Icons.logout_rounded),
            title: Text(auth.isGuest ? 'Exit guest mode' : 'Log out (${auth.current.username})'),
                        onTap: () => _logout(auth, p), // 2026-12-31
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: cardBox(),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.eco_rounded, color: AppColors.primary),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                  'About Nexora\nFocus, tasks and progress in one calm place. All your data stays on your device.',
                  style: TextStyle(color: AppColors.muted)),
            ),
          ]),
        ),
      ]),
    );
  }
}